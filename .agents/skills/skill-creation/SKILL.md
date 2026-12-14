---
name: Skill Creation
description: Use when creating a new agent skill, restructuring an existing one, or extracting a recurring workflow into a reusable skill under `.agents/skills/`. TRIGGER when the user says "create a skill", "new skill", "scaffold a skill", "turn this into a skill", "review a skill", "re-write skills", or asks how skills are authored in this repo. SKIP for editing the *content* of an already-scaffolded skill's reference file — only use this skill for shape/scaffolding/registration concerns.
usage: This skill is the source of truth for how skills are authored in this solution — where they live on disk, the frontmatter contract, the description style, what search scope they may assume, what naming abstractions are allowed, how to register them in the solution's `.slnx` file, `.claude/settings.json`, and `AGENTS.md`. It is intentionally self-contained - no `references/` subfolder.
---

# Skill Creation

This skill describes how to author a new agent skill in this repository. Everything you need is in this single file — there is no `references/` subfolder, and you should not add one when following this skill to scaffold others (unless the new skill's content genuinely warrants splitting).

## Where skills live

- All skills live under `.agents/skills/<skill-slug>/`.
- The skill's main file is always `SKILL.md` (uppercase, exact name) and acts as a **router**: a short description, a list of reference files, and `Related skills` links. Concrete rules, templates, and procedures live in the references, not in `SKILL.md`.
- Reference files live in `.agents/skills/<skill-slug>/references/*.md` and are the default. Prefer splitting a skill into **2–4 focused references** covering distinct sub-areas; readers (humans and agents) need to review one slice at a time, and a long monolithic `SKILL.md` is hard to scan and harder to maintain.
- A single-file skill (no `references/` folder) is valid only for genuinely small topics — one rule, one workflow, no separable sub-areas. When in doubt, split. If you find yourself adding a second `##` section beyond a short intro, that's usually the signal to extract a reference.

## Frontmatter contract

Every `SKILL.md` starts with YAML frontmatter:

```yaml
---
name: <Title Case Name>
description: <When to use this skill — see "Description style" below.>
usage: <One paragraph - what this skill helps the reader understand or do.>
---
```

- `name` — human-readable title (e.g. `Contracts Projects`), not the slug. The folder name is the slug.
- `description` — the dispatcher reads this to decide whether to load the skill. Make it specific and trigger-oriented. **Do not be vague.**
- `usage` — a fuller, prose-style summary aimed at the reader once the skill is open.

Reference files (when present) use a lighter frontmatter — just `name` and `description`.

### YAML gotcha: no `:` in inline values

The frontmatter is parsed as YAML, and YAML rejects an unquoted value on the same line as its key if that value contains a `:` — you will see the error **"It is forbidden to specify block composed value at the same line as key"**, because the parser tries to interpret the second `:` as the start of a nested mapping.

This is the single most common way to break a skill's frontmatter. It hits `description` and `usage` most often, because both tend to be prose with colons inside.

```text
# BAD — parser sees a second ":" and rejects the whole block
description: Use when scaffolding: commands, queries, DTOs.

# OK — quote the value
description: "Use when scaffolding: commands, queries, DTOs."

# OK — use an em-dash, a comma, or nothing instead of the inline colon
description: Use when scaffolding — commands, queries, DTOs.

# OK — block scalar on the next line, no quoting needed
description: >-
  Use when scaffolding: commands, queries, DTOs.
```

Rule of thumb: if a frontmatter value contains `:` (or starts with `{`, `[`, `&`, `*`, `!`, `|`, `>`, `'`, `"`, `%`, `@`, `` ` ``), either rewrite the value to drop the special character, wrap the value in double quotes, or move it to a `>-` block scalar on the next line. Prefer rewriting — quoting is fine, but it makes the frontmatter harder to scan.

## Description style

Follow the established pattern in this repo. A good description has three parts in one paragraph:

1. **Use when …** — the positive trigger: the kinds of tasks, file paths, or vocabulary that should pull this skill in.
2. **TRIGGER on …** — concrete patterns: glob paths, exact phrases the user might type, or domain terms. Helps the dispatcher disambiguate.
3. **SKIP for …** — the negative boundary: closely related work that belongs to a *different* skill, named via `[[other-skill]]`. This is what prevents two skills from claiming the same task.

Keep it specific and grounded in this codebase. Avoid generic phrasing like "use when working on code" — that fires on everything and helps nothing.

## Body structure

Use these sections, in roughly this order, only as needed:

- **Quick Start / When to use** — when the skill *applies*. Skip if the description already covers it.
- **Where this lives** — the files, folders, or projects the skill governs.
- **Conventions / Rules** — the actual content: what to do, what not to do, with short examples.
- **How to add / change / remove** — numbered, copy-pasteable steps for the common operations.
- **What does NOT live here** — explicit hand-offs to other skills.
- **Verification** — the commands a reader can run to prove the change works (e.g. `dotnet build`, `dotnet test`).
- **Related skills** — `[[skill-slug]]` links to neighbours, with one line each on when to cross over.

Not every skill needs every section. Lead with the most useful information for the most common task.

## Naming and abstraction rules

When writing skill content, stay at the *pattern* level, not the *instance* level:

- **No specific test class or test method names.** Refer to "the unit test project" or "an architectural test", never `EmailHandlerShould_SendOnRequest`. Test names rot, conventions don't.
- **No specific implementation method names.** Refer to "the command handler", "the query handler", "the repository", "the migration class" — generic shapes like *Handlers*, *Repositories*, *Migrations*, *Endpoints*, *Workers*. Never `SendEmailCommandHandler.HandleAsync` or anything that pins the skill to a single file.
- **No specific feature / ticket / incident IDs** in the skill body. If a rule exists because of a past incident, capture *why* in one short clause, not the ticket number.
- **Stable identifiers only.** Project names, folder conventions (`Abstractions/`, `Migrations/`), root files (`Directory.Build.props`, `.editorconfig`, the `.slnx` file), and central packages are fine — they are part of the solution's contract and change rarely.

If you find yourself reaching for a concrete example to make a point, prefer a generic placeholder like `<ProjectName>.Application` over a real project.

## Search scope a skill may assume

When a skill instructs the reader (or a future agent following the skill) to "find" something, it may only search inside these top-level locations:

- `src/`
- `test/`

Anything outside that scope (root-level files, `.git`, `.idea`, `.claude`, `.agents`, build output, NuGet caches) is off-limits for skill-driven search. Root-level files that are *named explicitly* in a skill (e.g. `Directory.Build.props`, the `.slnx` file, `AGENTS.md`, `.editorconfig`) are fine — those are addressed directly, not discovered via search.

Do not write skill instructions that say "grep the whole repo" or "find all files matching X". Always scope the search to one or more of the locations above.

## Registering the skill in the solution

A skill is not done until it is wired into the solution's `.slnx` file. Both the `SKILL.md` and any reference files must appear as `<File Path="…" />` entries under the solution's `/Solution Items/` **virtual folder** so they show up in the IDE solution tree.

> `/Solution Items/` here is a folder *inside* the solution's `.slnx` file, not a directory on disk — there is no such directory in the repository. A `<Folder Name="…">` names where a file appears in the IDE tree; the `<File Path="…">` beside it is the real location, which for skills is always under `.agents/skills/`.

Add two folders to the solution's `.slnx` file:

```xml
<Folder Name="/Solution Items/agents/skills/<skill-slug>/">
  <File Path=".agents/skills/<skill-slug>/SKILL.md" />
</Folder>
```

If the skill has reference files, also add:

```xml
<Folder Name="/Solution Items/agents/skills/<skill-slug>/references/">
  <File Path=".agents/skills/<skill-slug>/references/<ref-1>.md" />
  <File Path=".agents/skills/<skill-slug>/references/<ref-2>.md" />
</Folder>
```

Keep the folders in alphabetical order, next to the existing skills' entries.

Never reference a skill file from the solution's `.slnx` file without also creating the file, and never create the file without registering it — both halves must land in the same commit.

## Registering the skill in `.claude/settings.json`

This is **as important as** registering the skill in the solution's `.slnx` file. Without it, every Claude Code invocation of the skill triggers a permission prompt — the file is reachable through the `.claude/skills` symlink, but the harness still asks before loading it. The allow entry is what removes the prompt.

Add the slug to the `permissions.allow` array in `.claude/settings.json` (the project file checked into the repo — **not** `.claude/settings.local.json`, which is personal and gitignored):

```json
{
  "permissions": {
    "allow": [
      "...",
      "Skill(<skill-slug>)",
      "..."
    ]
  }
}
```

Keep the `Skill(...)` entries in alphabetical order alongside the existing ones (`Skill(commit-messages)`, `Skill(dotnet-inspect)`, ...). The slug inside the parentheses must match the folder name under `.agents/skills/` exactly.

The same pairing rule applies as for the slnx: never add a `Skill(...)` entry for a skill that does not exist, and never ship a new skill without the matching `Skill(<slug>)` allow entry — both halves must land in the same commit.

## Announcing the skill to agents

The skills under `.agents/skills/` are the canonical source, and there are no content mirrors to keep in sync — only two pointers, both of which are cheap:

1. **AGENTS.md** — add the new skill to the "Agent skills" bullet list with a one-line summary. Keep that section sorted to match the on-disk order. This is what AGENTS.md-only agents read.
2. **Claude Code** — the `.claude/skills` symlink already exposes the file, but the harness still prompts for permission on every invocation unless the slug is in the `permissions.allow` array of `.claude/settings.json`. See "Registering the skill in `.claude/settings.json`" above — that registration is a hard requirement, not a nicety.

Do **not** add a per-tool copy or summary of a skill anywhere else in the repository. Config for other assistants (Cursor, Copilot, OpenCode, Gemini, …) is intentionally not committed — restated copies went stale silently, which is exactly what the symlink arrangement exists to avoid.

## File format rules

Skills inherit the solution-wide file conventions:

- UTF-8, no BOM unless the file already has one — match what the existing skills use.
- File content ends in a single trailing newline.
- Markdown is the only supported format for skill bodies.

## How to add a new skill

1. Pick a slug: kebab-case, short, descriptive, matching the topic (e.g. `skill-creation`, `commit-messages`).
2. Sketch the references first: list the 2–4 sub-areas the skill needs to cover and pick a slug for each (e.g. for `commit-messages`: `rule-sources`, `changing-the-convention`, `enforcement`). If you can't think of more than one sub-area, a single-file skill is fine — but try harder before defaulting to that.
3. Create `.agents/skills/<slug>/references/<topic>.md` for each sub-area, with the lighter frontmatter (`name`, `description`).
4. Create `.agents/skills/<slug>/SKILL.md` as a thin router: frontmatter + a short intro + a bullet list pointing at each reference + `Related skills` links.
5. Register the new files in the solution's `.slnx` file under `/Solution Items/agents/skills/<slug>/` and `/Solution Items/agents/skills/<slug>/references/`.
6. Add `Skill(<slug>)` to the `permissions.allow` array in `.claude/settings.json` (the project file, not `.claude/settings.local.json`).
7. Nothing to do for Claude Code beyond step 6 — `.claude/skills` is a symlink to the whole `.agents/skills/` directory, so a new skill appears there automatically. Never add a copy under it.
8. Append a one-line entry to the "Agent skills" list in `AGENTS.md`.
9. Verify: open the solution's `.slnx` file in the IDE and confirm the new files appear in its `Solution Items` tree; run `dotnet build` on it to confirm nothing about the slnx edit broke the load; invoke the skill once from a fresh Claude Code session to confirm no permission prompt appears.

## How to amend, remove or rename a skill

- Renaming the slug is a four-place change: the folder under `.agents/skills/`, the entries in the solution's `.slnx` file, the `Skill(...)` entry in `.claude/settings.json`, and the bullet in `AGENTS.md`. Update all four in one commit.
- Amending a skill's *content* is a one-place change — edit the file under `.agents/skills/` and you are done. `.claude/skills` is a directory symlink and needs nothing. Only revisit `AGENTS.md` if the one-line summary there no longer describes the skill.
- When deleting, also search the skills for `[[old-slug]]` links in other skills' bodies and either retarget them or remove the dangling link.

## What does NOT live here

- The *content* of any specific skill — that belongs in the target skill's own `SKILL.md` / references.
- Anything about how the runtime *dispatches* skills — this skill governs authoring, not dispatch.

## Related skills

- [[commit-messages]] — the one skill that ships with a `references/` folder; consult it when deciding whether to split your skill.
