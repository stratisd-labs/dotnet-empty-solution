---
name: Enforcement
description: How the commit-msg hook and the CI job enforce the convention, how the hook is installed in a fresh clone, the escape hatches, and what to check when the hook is not running.
---

# Enforcement

Two enforcement points, both calling `scripts/lint-commit-message.sh`, so a message that passes
locally passes in CI.

## Locally — the commit-msg hook

`.githooks/commit-msg` execs the linter. Git finds it because `core.hooksPath` points at `.githooks`.

That setting is **per clone**. It lives in `.git/config`, which is never cloned — git deliberately
refuses to let a repository point at its own hook scripts on clone, because that would make cloning
an untrusted repository execute its code. So something local has to opt in once.

Here that is the first build of the solution. The `ConfigureGitHooksPath` target in
`Directory.GitHooks.targets` runs after a build, sets `core.hooksPath`, and drops a stamp file inside
`.git/` so it is a once-per-clone cost rather than a git invocation on every project of every build.
`Directory.Build.targets` imports it for projects and `Directory.Solution.targets` for the solution,
so it also runs on a solution with no projects yet. It is inert in CI, where hooks never run, and
`-p:EnableGitHooks=false` switches it off.

To wire it up without building:

```bash
git config core.hooksPath .githooks
```

### When the hook is not running

In order:

```bash
git config --get core.hooksPath     # expect .githooks — if empty, the target has not run
ls .git/hooks-path.stamp            # present means the target already ran for this clone
```

An empty `core.hooksPath` with the stamp **present** means the setting was removed after the target
ran. Delete the stamp and build again, or set it by hand.

Note that `core.hooksPath` *replaces* `.git/hooks` rather than adding to it, so any personal hook
kept there stops running once it is set.

There is a genuine gap worth knowing about — a clone that commits before its first build has no hook
yet. CI is the backstop for exactly that case.

## In CI — the Commit messages job

`.github/workflows/commits-on-pr.yml` runs two steps on every pull request:

| Step                               | What it runs                  |
|------------------------------------|-------------------------------|
| Check commit messages              | `--range origin/<base>..HEAD` |
| Check the documentation is in sync | `--check-docs`                |

The range is `origin/<base>..HEAD` rather than the event's base SHA, so merging the base branch back
into a pull request does not drag other people's commits into its report. The second step runs even
when the first fails, so one push surfaces both problems.

Because CI only reads the range a pull request adds, existing history is never re-linted. Tightening
a rule does not retroactively fail old commits.

## Escape hatches

- `git commit --no-verify` skips the hook. It does not skip CI.
- Merge, `Revert "…"`, `fixup!`, `squash!`, `amend!` and the initial commit are exempt by design —
  git writes those subjects, and rejecting them would only ever block a legitimate merge. The list is
  `is_exempt`.

## Trying a message without committing

```bash
./scripts/lint-commit-message.sh --message 'feat(solution): accept a display name'
./scripts/lint-commit-message.sh --range origin/main..HEAD
```
