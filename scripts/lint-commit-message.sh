#!/usr/bin/env bash
#
# The single definition of this repository's commit message rules.
#
# Both enforcement points call this script, so the rule is never stated twice:
#   - locally, by the `commit-msg` hook in .githooks/ (wired up via core.hooksPath)
#   - in CI, by the "Commit messages" job in .github/workflows/commits-on-pr.yml
#
# The convention is Conventional Commits with a *required* scope:
#
#     type(scope): description
#
# See docs/commit-messages.md for the prose version, the rationale, and the escape hatches.

# The backticks in FIXED_SCOPES and the printf format are markdown, not command substitutions.
# shellcheck disable=SC2016
set -euo pipefail

readonly MAX_HEADER_LENGTH=72
readonly MAX_BODY_LINE_LENGTH=100

# The 11 types from @commitlint/config-conventional.
readonly TYPES=(build chore ci docs feat fix perf refactor revert style test)

# Shown by --help on a failure, and generated into the Examples section of docs/commit-messages.md.
# --check-docs lints every one, so an example the linter would reject cannot survive there.
readonly EXAMPLES=(
  'build(solution): pin the sdk version in global.json'
  'chore(deps): update the opentelemetry packages'
  'docs(agents): document the project layout'
  'ci(ci): run the tests on every pull request'
  'fix(git): let the hook accept merge commits'
  'test(tests): share one fixture between the api tests'
  'chore(release): bump the version to 1.2.0'
  'feat(solution)!: move every project to the next target framework'
)

# Scopes that do not correspond to a folder directly under src/, and so cannot be derived from the
# tree. Each entry is 'scope|what it covers'; the second field is markdown, and is the only source for
# the Scopes table in docs/commit-messages.md. Add a scope here, then run --write-docs.
readonly FIXED_SCOPES=(
  'agents|`.claude`, `.agents/skills`, `AGENTS.md`, `CLAUDE.md`'
  'ci|`.github/workflows`, `.github/actions`, and anything else that only runs in CI'
  'deps|NuGet bumps in `Directory.Packages.props` and the lock files'
  'docs|`docs/`, `README.md`'
  'git|`.githooks/`, `.gitattributes`, `.gitignore`, and `scripts/lint-commit-message.sh`'
  'release|Version bumps and tags'
  'solution|`Directory.Build.*`, the `.slnx` file, `.editorconfig`, `global.json`'
  'tests|Anything under `test/` not better attributed to the code under test'
)

# The documentation this script generates, relative to the repository root.
readonly DOCS_FILE='docs/commit-messages.md'

repo_root() {
  git rev-parse --show-toplevel 2>/dev/null || printf '%s\n' "$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
}

# Immediate subdirectories of $1, one per line. Portable: `find -printf` is GNU-only.
list_directories() {
  local directory
  for directory in "$1"/*/; do
    [ -d "$directory" ] || continue
    basename "$directory"
  done
}

# The scope names alone, without the prose that only the generated table needs.
fixed_scope_names() {
  local entry
  for entry in "${FIXED_SCOPES[@]}"; do
    printf '%s\n' "${entry%%|*}"
  done
}

# Project scopes are derived from the tree rather than hard-coded, so adding a folder under src/
# widens the allowed set without anyone remembering to edit this file.
#
#   src/Orders         -> orders
#   src/Orders.Api     -> ordersapi   (dots are dropped, so the scope is one word)
allowed_scopes() {
  local root
  root="$(repo_root)"

  {
    list_directories "$root/src"
    fixed_scope_names
  } | tr '[:upper:]' '[:lower:]' | tr -d '.' | sort -u
}

# Conventional Commits' own exemptions, plus git's generated merge and revert subjects. These land in
# history without anyone typing them, so failing them would only ever block a legitimate merge.
is_exempt() {
  local header="$1"
  [[ "$header" =~ ^(Merge|Revert|Reverts)[[:space:]] ]] ||
    [[ "$header" =~ ^(fixup|squash|amend)! ]] ||
    [[ "$header" =~ ^Initial[[:space:]]commit$ ]]
}

# Strips what git itself would strip before recording the message: comment lines, and everything
# from the `--verbose` scissors line down. The commit-msg hook runs *before* that cleanup, so
# without this every `git commit` without -m would be linted against the instructional comments.
strip_comments() {
  sed -e '/^# *-* >8 -*/,$d' -e '/^#/d'
}

lint_message() {
  local message="$1" label="$2"
  local -a violations=()

  local header
  header="$(printf '%s\n' "$message" | sed -n '1p')"

  if is_exempt "$header"; then
    return 0
  fi

  local types_pattern
  types_pattern="$(IFS='|'; printf '%s' "${TYPES[*]}")"

  if [[ ! "$header" =~ ^($types_pattern)(\(([^()]*)\))?(!)?:[[:space:]](.+)$ ]]; then
    violations+=("the subject is not 'type(scope): description'.")
    local typed lowered
    if [[ "$header" =~ ^([a-zA-Z]+)(\(([^()]*)\))?!?: ]]; then
      typed="${BASH_REMATCH[1]}"
      lowered="$(printf '%s' "$typed" | tr '[:upper:]' '[:lower:]')"
    fi
    if [[ -n "${typed:-}" ]] && [[ " ${TYPES[*]} " != *" $lowered "* ]]; then
      violations+=("  '$typed' is not a known type. Use one of: ${TYPES[*]}")
    fi
  else
    local scope="${BASH_REMATCH[3]}" description="${BASH_REMATCH[5]}"

    if [[ -z "$scope" ]]; then
      violations+=("the scope is required — write 'type(scope): ...', not 'type: ...'.")
    else
      # A change that genuinely spans areas may list several: feat(users,tenants): ...
      local part
      IFS=',' read -ra scope_parts <<< "$scope"
      for part in "${scope_parts[@]}"; do
        part="$(printf '%s' "$part" | tr -d '[:space:]')"
        if [[ -z "$part" ]]; then
          violations+=("the scope list has an empty entry.")
        elif ! grep -qxF "$part" <<< "$(allowed_scopes)"; then
          violations+=("'$part' is not an allowed scope.")
        fi
      done
    fi

    # Lower case throughout, not merely in first position — stricter than config-conventional. The
    # cost is that a PascalCase type name cannot appear in a subject; identifiers go in the body.
    if [[ "$description" =~ [[:upper:]] ]]; then
      violations+=("the description must be lower case throughout: '${description}'.")
    fi

    if [[ "$description" =~ \.$ ]]; then
      violations+=("the description must not end with a period.")
    fi
  fi

  if (( ${#header} > MAX_HEADER_LENGTH )); then
    violations+=("the subject is ${#header} characters; the limit is ${MAX_HEADER_LENGTH}.")
  fi

  local -a lines=()
  local raw
  while IFS= read -r raw; do
    lines+=("$raw")
  done <<< "$message"

  if (( ${#lines[@]} > 1 )) && [[ -n "${lines[1]// }" ]]; then
    violations+=("the body must be separated from the subject by a blank line.")
  fi

  local index line
  for index in "${!lines[@]}"; do
    (( index < 2 )) && continue
    line="${lines[$index]}"
    # Only lines that *could* have been wrapped are measured. A line carrying a URL, a namespace or a
    # stack frame longer than the limit has no break point, and rewrapping it would not help anyone.
    local token longest_token=0
    for token in $line; do
      (( ${#token} > longest_token )) && longest_token=${#token}
    done
    (( longest_token > MAX_BODY_LINE_LENGTH )) && continue
    if (( ${#line} > MAX_BODY_LINE_LENGTH )); then
      violations+=("body line $((index + 1)) is ${#line} characters; the limit is ${MAX_BODY_LINE_LENGTH}.")
    fi
  done

  if (( ${#violations[@]} == 0 )); then
    return 0
  fi

  local red='' reset=''
  if [[ -t 2 ]]; then
    red=$'\033[31m'
    reset=$'\033[0m'
  fi

  printf '\n  %s✗%s %s\n' "$red" "$reset" "$label" >&2
  printf '    %s\n' "$header" >&2
  printf '\n' >&2
  printf '    - %s\n' "${violations[@]}" >&2
  return 1
}

# --- Generated documentation ------------------------------------------------------------------
#
# The scope table and examples in docs/commit-messages.md are written from the arrays above, so the
# rules stay defined once. Nothing regenerates on its own: --write-docs is deliberate, CI runs
# --check-docs.

render_fixed_scopes_table() {
  printf '| Scope | Covers |\n'
  printf '|-------|--------|\n'
  local entry
  for entry in "${FIXED_SCOPES[@]}"; do
    printf '| `%s` | %s |\n' "${entry%%|*}" "${entry#*|}"
  done
}

render_examples_block() {
  printf '```\n'
  printf '%s\n' "${EXAMPLES[@]}"
  printf '```\n'
}

# Prints $1 with the generated block named $2 replaced by the contents of the file $3.
replace_generated_block() {
  local file="$1" name="$2" content_file="$3"
  local begin="<!-- BEGIN GENERATED: ${name} -->"
  local end="<!-- END GENERATED: ${name} -->"

  if ! grep -qxF -- "$begin" "$file" || ! grep -qxF -- "$end" "$file"; then
    printf 'error: %s has no "%s" generated block.\n' "$file" "$name" >&2
    return 2
  fi

  awk -v begin="$begin" -v end="$end" -v content="$content_file" '
    $0 == begin { print; while ((getline line < content) > 0) print line; close(content); skip = 1; next }
    $0 == end   { skip = 0; print; next }
    !skip       { print }
  ' "$file"
}

# Prints the documentation file as it should look for the rules currently in this script.
render_docs() {
  local file="$1"
  local tmp status=0
  tmp="$(mktemp -d)"

  render_fixed_scopes_table > "$tmp/fixed-scopes"
  render_examples_block > "$tmp/examples"

  if replace_generated_block "$file" 'fixed-scopes' "$tmp/fixed-scopes" > "$tmp/step-1"; then
    replace_generated_block "$tmp/step-1" 'examples' "$tmp/examples" || status=$?
  else
    status=$?
  fi

  rm -rf "$tmp"
  return $status
}

write_docs() {
  local file rendered status=0
  file="$(repo_root)/$DOCS_FILE"
  rendered="$(mktemp)"

  if render_docs "$file" > "$rendered"; then
    if cmp -s "$file" "$rendered"; then
      printf '%s is already up to date.\n' "$DOCS_FILE"
    else
      cat "$rendered" > "$file"
      printf 'Updated %s.\n' "$DOCS_FILE"
    fi
  else
    status=$?
  fi

  rm -f "$rendered"
  return $status
}

# Verifies the generated blocks match, and that every documented example still passes the linter.
check_docs() {
  local file rendered failures=0
  file="$(repo_root)/$DOCS_FILE"
  rendered="$(mktemp)"

  if ! render_docs "$file" > "$rendered"; then
    rm -f "$rendered"
    return 2
  fi

  if ! cmp -s "$file" "$rendered"; then
    printf 'error: the generated blocks in %s are stale.\n\n' "$DOCS_FILE" >&2
    diff -u --label "$DOCS_FILE (committed)" --label "$DOCS_FILE (expected)" "$file" "$rendered" >&2 || true
    printf '\nRun ./scripts/lint-commit-message.sh --write-docs and commit the result.\n' >&2
    failures=1
  fi

  rm -f "$rendered"

  local example
  for example in "${EXAMPLES[@]}"; do
    if ! lint_message "$example" 'unused' 2>/dev/null; then
      printf 'error: a documented example does not pass the linter: %s\n' "$example" >&2
      failures=1
    fi
  done

  if (( failures == 0 )); then
    printf '%s is in sync, and all %d examples pass.\n' "$DOCS_FILE" "${#EXAMPLES[@]}"
  fi

  return $failures
}

print_help() {
  cat <<'USAGE'
Lints commit messages against this repository's Conventional Commits convention.

Usage:
  lint-commit-message.sh <file>              Lint the message in <file> (the commit-msg hook's mode).
  lint-commit-message.sh --range <range>     Lint every non-merge commit in a git revision range.
  lint-commit-message.sh --message <text>    Lint a literal message. Useful for trying the rules out.
  lint-commit-message.sh --types             Print the allowed types and exit.
  lint-commit-message.sh --scopes            Print the allowed scopes and exit.
  lint-commit-message.sh --check-docs        Verify docs/commit-messages.md matches these rules.
  lint-commit-message.sh --write-docs        Regenerate the docs after changing a rule here.

See docs/commit-messages.md.
USAGE
}

print_convention() {
  cat >&2 <<USAGE

  The convention is Conventional Commits with a required scope:

    type(scope): description

    - type        one of: ${TYPES[*]}
    - scope       one of the areas listed by scripts/lint-commit-message.sh --scopes
                  (several may be comma-separated: 'feat(users,tenants): ...')
    - description imperative mood, lower case throughout, no trailing period, <= ${MAX_HEADER_LENGTH} chars
    - '!' before the colon marks a breaking change: 'feat(users)!: ...'

  For example:

USAGE
  printf '    %s\n' "${EXAMPLES[@]:0:3}" >&2
  cat >&2 <<'USAGE'

  Full rules and rationale: docs/commit-messages.md
USAGE
}

main() {
  local failures=0

  case "${1:-}" in
    --help | -h | '')
      print_help
      exit 0
      ;;
    --types)
      printf '%s\n' "${TYPES[@]}"
      exit 0
      ;;
    --scopes)
      allowed_scopes
      exit 0
      ;;
    --check-docs)
      check_docs
      exit $?
      ;;
    --write-docs)
      write_docs
      exit $?
      ;;
    --message)
      lint_message "${2:-}" 'The commit message is not valid.' || failures=1
      ;;
    --range)
      local range="${2:-}"
      if [[ -z "$range" ]]; then
        printf 'error: --range needs a git revision range, e.g. origin/main..HEAD\n' >&2
        exit 2
      fi
      local -a commits=()
      local revision
      while IFS= read -r revision; do
        [[ -n "$revision" ]] && commits+=("$revision")
      done < <(git rev-list --no-merges --reverse "$range")
      if (( ${#commits[@]} == 0 )); then
        printf 'No commits to check in %s.\n' "$range"
        exit 0
      fi
      printf 'Checking %d commit(s) in %s.\n' "${#commits[@]}" "$range"
      local commit
      for commit in "${commits[@]}"; do
        lint_message "$(git log -1 --format=%B "$commit")" "${commit:0:8}" || failures=1
      done
      ;;
    -*)
      printf 'error: unknown option %s\n' "$1" >&2
      print_help >&2
      exit 2
      ;;
    *)
      if [[ ! -f "$1" ]]; then
        printf 'error: no such file: %s\n' "$1" >&2
        exit 2
      fi
      lint_message "$(strip_comments < "$1")" 'The commit message is not valid.' || failures=1
      ;;
  esac

  if (( failures != 0 )); then
    print_convention
    exit 1
  fi

  exit 0
}

main "$@"
