---
name: Changing the Convention
description: Step-by-step procedures for adding a scope or type, changing a length limit, or changing the subject rules, each ending in the commands that prove the change is consistent everywhere.
---

# Changing the convention

Every procedure here ends the same way, so start with that.

## Always finish with

```bash
./scripts/lint-commit-message.sh --write-docs   # regenerate the blocks in docs/commit-messages.md
./scripts/lint-commit-message.sh --check-docs   # prove they match, and that the examples still pass
```

Nothing regenerates the documentation on its own — not the build, not the hook. The write is
deliberate; the check is what CI runs on every pull request. Commit the regenerated documentation in
the same commit as the rule change.

## Add a fixed scope

Only for an area with **no folder** directly under `src/`. A new project folder needs no change at
all — see [rule-sources.md](rule-sources.md).

1. Add an entry to `FIXED_SCOPES` in `scripts/lint-commit-message.sh`, keeping the array
   alphabetical and using the `scope|what it covers` shape. The second field is Markdown and becomes
   a table row, so wrap paths and file names in backticks.
2. Run the two commands above.
3. Confirm the new scope resolves and is accepted:

   ```bash
   ./scripts/lint-commit-message.sh --scopes | grep -x '<new-scope>'
   ./scripts/lint-commit-message.sh --message 'chore(<new-scope>): confirm the new scope'
   ```

Removing one is the same in reverse — but check first whether existing history uses it, because the
CI job only reads the range a pull request adds and will not retroactively fail old commits.

## Add or remove a type

The set mirrors `@commitlint/config-conventional`, so a contributor moving between projects learns
one vocabulary. Diverging is a deliberate decision, not a convenience.

1. Edit the `TYPES` array.
2. Update the types row in the rules table in `docs/commit-messages.md` — that table is **not**
   generated.
3. Run the two commands above, then `./scripts/lint-commit-message.sh --types` to confirm the set.

## Change a length limit

1. Edit `MAX_HEADER_LENGTH` or `MAX_BODY_LINE_LENGTH`.
2. Update the handwritten mentions — the rules table in `docs/commit-messages.md` and the
   commit-message bullet in `AGENTS.md` both state the number in prose.
3. Run the two commands above.

The usage text inside the script interpolates the constant, so it needs nothing.

## Change a subject rule

The subject-case and trailing-period checks live inside `lint_message`. When changing either:

1. Edit the check.
2. Update its explanatory comment — the current one records *why* the rule is absolute and what it
   costs, and a stale rationale is worse than none.
3. Update the description line in the script's usage text, the rules table in
   `docs/commit-messages.md`, and the bullet in `AGENTS.md`. All three describe the rule in prose and
   none of them is generated.
4. Add an example to `EXAMPLES` that exercises the new behavior, so the check keeps it honest.
5. Run the two commands above.

## Which scope to use for the change itself

Use `git` for the linter and the hook, and `ci` for the workflow that calls them — a change touching
both takes `git,ci`. A change confined to `docs/commit-messages.md` is `docs`, and a change to this
skill is `agents`.
