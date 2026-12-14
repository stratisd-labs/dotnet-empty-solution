---
name: Commit Messages
description: Use when changing this repository's commit-message convention — adding or removing a scope or type, changing a length limit or the subject-case rule, or updating the commit-message documentation. TRIGGER on the file paths `scripts/lint-commit-message.sh`, `.githooks/**`, `docs/commit-messages.md`, `.github/workflows/commits-on-pr.yml`, or when the user mentions "Conventional Commits", "commit scope", "allowed scopes", "commit-msg hook", "lint-commit-message", or asks why a commit message was rejected. SKIP for simply writing an ordinary commit message — the rules for that are in `AGENTS.md` and `docs/commit-messages.md`. SKIP for scaffolding or registering a skill, which belongs to [[skill-creation]].
usage: The convention is defined exactly once, in `scripts/lint-commit-message.sh`, and restated in a few places that must move with it. This skill is the map — which array declares which rule, which documentation is generated and which is written by hand, and what to run to prove a change landed everywhere.
---

# Commit Messages

The convention itself — what a valid message looks like — is documented in
[docs/commit-messages.md](../../../docs/commit-messages.md) and summarized in `AGENTS.md`. **This
skill is not about writing a message. It is about changing the rules.**

The rules live in one place, `scripts/lint-commit-message.sh`. Both enforcement points call that
script, and the parts of the documentation that restate its data are generated from it. What is left
is a small hand-maintained surface, and this skill exists so that surface does not drift.

## References

- **[rule-sources.md](references/rule-sources.md)** — where every individual rule is declared, which
  scopes are derived from the tree rather than listed, and which documentation blocks are generated.
  Read this first.
- **[changing-the-convention.md](references/changing-the-convention.md)** — copy-pasteable procedures
  for adding a scope or a type, changing a limit, or changing the subject rules, each ending in the
  commands that prove the change is consistent.
- **[enforcement.md](references/enforcement.md)** — the `commit-msg` hook and the CI job, how the
  hook gets installed in a fresh clone, the escape hatches, and what to check when the hook is not
  running.

## The one rule that matters

Never edit the generated blocks in `docs/commit-messages.md` by hand, and never add a project scope
by hand. Change the array in the script, then run:

```bash
./scripts/lint-commit-message.sh --write-docs
./scripts/lint-commit-message.sh --check-docs
```

CI runs `--check-docs` on every pull request, so a half-finished change fails there rather than
rotting quietly.

## Related skills

- [[skill-creation]] — how skills such as this one are authored and registered.
