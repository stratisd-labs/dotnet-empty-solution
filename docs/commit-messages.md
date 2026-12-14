# Commit messages

Commit messages follow [Conventional Commits](https://www.conventionalcommits.org/) with a **required
scope**:

```
type(scope): description
```

## The rules

| Rule | Detail |
|------|--------|
| **type** | One of `build`, `chore`, `ci`, `docs`, `feat`, `fix`, `perf`, `refactor`, `revert`, `style`, `test`. `./scripts/lint-commit-message.sh --types` prints them. |
| **scope** | Required, and must be one of the areas below. Several may be comma-separated: `feat(orders,billing): …`. |
| **description** | Imperative mood (`add`, not `added`), lower case throughout, no trailing period. |
| **subject length** | The whole first line is at most 72 characters, so it is not truncated in `git log --oneline` or on GitHub. |
| **breaking change** | `!` before the colon: `feat(orders)!: drop the v1 create contract`. |
| **body** | Optional. Separated from the subject by a blank line, and wrapped at 100 characters. Lines containing a URL or other unbreakable token are exempt. |

The rule on the description is absolute: **no capital anywhere in the description**, not merely in
first position. A PascalCase type name therefore cannot appear in a subject; name it in the body,
which is unrestricted:

```
feat(orders): accept a display name when creating an order

CreateOrderCommand and the matching handler take an optional DisplayName.
```

### Exempt messages

Merge commits, `Revert "…"` subjects, `fixup!`, `squash!` and `amend!` commits, and `Initial commit`
are skipped. Git writes those, not you, and rejecting them would only ever block a legitimate merge.

## Scopes

Print the current list at any time:

```bash
./scripts/lint-commit-message.sh --scopes
```

**Project scopes come from the tree.** Every folder directly under `src/` is a scope, lower-cased with
its dots removed: `src/Orders` gives `orders`, and `src/Orders.Api` gives `ordersapi`. Adding a
project folder widens the allowed set on its own, with no edit to the script.

The rest are areas with no folder of their own. They are declared in `FIXED_SCOPES` in
`scripts/lint-commit-message.sh`, and the table below is generated from that array. Add a scope
there, run `./scripts/lint-commit-message.sh --write-docs`, and commit both. Editing the rows by
hand is caught by CI, which runs `--check-docs` on every pull request.

<!-- BEGIN GENERATED: fixed-scopes -->
| Scope | Covers |
|-------|--------|
| `agents` | `.claude`, `.agents/skills`, `AGENTS.md`, `CLAUDE.md` |
| `ci` | `.github/workflows`, `.github/actions`, and anything else that only runs in CI |
| `deps` | NuGet bumps in `Directory.Packages.props` and the lock files |
| `docs` | `docs/`, `README.md` |
| `git` | `.githooks/`, `.gitattributes`, `.gitignore`, and `scripts/lint-commit-message.sh` |
| `release` | Version bumps and tags |
| `solution` | `Directory.Build.*`, the `.slnx` file, `.editorconfig`, `global.json` |
| `tests` | Anything under `test/` not better attributed to the code under test |
<!-- END GENERATED: fixed-scopes -->

A change to a project's tests takes that project's scope (`test(orders): …`, not `test(tests): …`).
The `tests` scope is for the test infrastructure itself.

## Examples

<!-- BEGIN GENERATED: examples -->
```
build(solution): pin the sdk version in global.json
chore(deps): update the opentelemetry packages
docs(agents): document the project layout
ci(ci): run the tests on every pull request
fix(git): let the hook accept merge commits
test(tests): share one fixture between the api tests
chore(release): bump the version to 1.2.0
feat(solution)!: move every project to the next target framework
```
<!-- END GENERATED: examples -->

## Where it is enforced

**Locally**, by the `commit-msg` hook in [`.githooks/`](../.githooks/README.md). Git finds it because
`core.hooksPath` points there, which the `ConfigureGitHooksPath` target in `Directory.GitHooks.targets`
sets the first time you build the solution. It never runs in CI, and you can switch it off with
`-p:EnableGitHooks=false`. To wire it up without building:

```bash
git config core.hooksPath .githooks
```

**In CI**, by the *Commit messages* job in `.github/workflows/commits-on-pr.yml`, which runs the same
script over every non-merge commit in `origin/<base>..HEAD`, and checks that this page is in sync
with the script.

Both call `scripts/lint-commit-message.sh`, so the rule is defined once. Try a message against it
without committing:

```bash
./scripts/lint-commit-message.sh --message 'feat(solution): accept a display name'
```

### What this does *not* cover

The hook is a convenience: `git commit --no-verify` skips it, and it never runs on the server. The CI
job only sees commits that arrive through a pull request, so **a commit pushed straight to `main`
bypasses both.** To hold the convention for the whole history, add a branch protection rule on
`main` that requires pull requests and the *Commit messages* check. That is a repository setting, not
a file in this repository.

Existing history is left alone. The CI job only ever reads the range a pull request adds.
