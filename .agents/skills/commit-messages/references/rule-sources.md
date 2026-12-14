---
name: Rule Sources
description: Where each commit-message rule is declared, which scopes are derived from the repository tree, and which parts of the documentation are generated rather than written.
---

# Rule sources

Everything the linter enforces is declared in `scripts/lint-commit-message.sh`. Nothing else in the
repository defines a rule — the hook and the CI job both call that script, so there is no second
implementation to keep in step.

## Which rule lives where

Refer to these by name rather than by line number.

| Rule                                         | Declared in                                     |
|----------------------------------------------|-------------------------------------------------|
| Allowed types                                | the `TYPES` array                               |
| Fixed scopes, and the prose describing each  | the `FIXED_SCOPES` array                        |
| Maximum subject length                       | `MAX_HEADER_LENGTH`                             |
| Maximum body line length                     | `MAX_BODY_LINE_LENGTH`                          |
| Description must be lower case throughout    | the case check inside `lint_message`            |
| Subject must not end with a period           | the trailing-period check inside `lint_message` |
| Blank line between subject and body          | `lint_message`                                  |
| Merge, revert and fixup exemptions           | `is_exempt`                                     |
| Documented examples                          | the `EXAMPLES` array                            |
| Where the generated documentation is written | `DOCS_FILE`                                     |

## Derived scopes are not listed anywhere

Project scopes are computed from the tree by `allowed_scopes`, not written down: every folder directly
under `src/`, lower-cased, with its dots removed (`src/Orders.Api` gives `ordersapi`).

This is deliberate. Creating a project folder widens the allowed set on its own, and no one has to
remember to edit the linter. **Never add a project scope to `FIXED_SCOPES`** — if a newly created
project is being rejected, the folder is the thing to check, not the array.

`FIXED_SCOPES` is only for areas with no folder of their own, such as the CI configuration or a
release tag.

Print the resolved set at any time:

```bash
./scripts/lint-commit-message.sh --scopes
```

## What is generated, and what is not

`docs/commit-messages.md` contains two blocks delimited by `<!-- BEGIN GENERATED: … -->` and
`<!-- END GENERATED: … -->` markers:

| Block          | Generated from                                       |
|----------------|------------------------------------------------------|
| `fixed-scopes` | the `FIXED_SCOPES` array, second field of each entry |
| `examples`     | the `EXAMPLES` array                                 |

Each `FIXED_SCOPES` entry is shaped `scope|what it covers`, and the second field is Markdown because
it is rendered straight into the table. Treat it as data, not as a comment.

Everything else is written by hand and has to be updated deliberately:

- the rest of `docs/commit-messages.md` — the rationale, the exemptions, the enforcement section;
- the commit-message bullet in `AGENTS.md`;
- the usage text inside the script, printed by `--help` and on every failure.

The last one is the easiest to forget, because it restates the rules in prose to whoever just had a
commit rejected. A rule change that does not reach it leaves the tool contradicting itself.

## The examples are checked, not trusted

`--check-docs` runs every entry in `EXAMPLES` through the linter. An example that would be rejected
is worse than no example at all, because the same list is printed on every failure. Adding one that
does not pass fails CI. Examples therefore use only fixed scopes, which exist in any checkout.
