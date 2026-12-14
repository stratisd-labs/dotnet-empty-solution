# Git hooks

Hooks that every clone of this repository shares. Git only looks here once `core.hooksPath` points at
this directory:

```bash
git config core.hooksPath .githooks
```

Building the solution does that for you (see the `ConfigureGitHooksPath` target in
`Directory.GitHooks.targets`), so in practice you never run it by hand.

| Hook         | What it does                                                                |
|--------------|-----------------------------------------------------------------------------|
| `commit-msg` | Runs `scripts/lint-commit-message.sh` over the message. See [docs/commit-messages.md](../docs/commit-messages.md). |

Two things worth knowing:

- `core.hooksPath` **replaces** `.git/hooks` rather than adding to it. Any local hook you keep in
  `.git/hooks` stops running once it is set; move it here, or into a personal hooks directory you
  point `core.hooksPath` at instead.
- A hook is a convenience, not a gate. `git commit --no-verify` skips it, and it does not run on the
  server. The enforcement that actually counts is the **Commit messages** job in
  `.github/workflows/commits-on-pr.yml`, which runs the same script over every commit in a pull
  request.
