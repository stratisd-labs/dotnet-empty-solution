# AGENTS Guidelines for this repository

This repository is an empty .NET solution: the layout, the build settings and the tooling are in place, and the projects are yours to add. Replace this paragraph with a short description of what your project does once it exists.

## Solution structure

- `src/`: the source code. Each project lives in its own folder directly under `src/` (for example `src/Orders.Api`, `src/Orders.Application`). The folder name is also the project's commit scope.
- `test/`: the tests, organised in the same structure as `src/`. A test project for `src/Orders.Application` is `test/Orders.Application.UnitTests`.
- The solution file (`*.slnx`) at the repository root lists both folders and the root files in its `Solution Items` folders. Every new root file goes there too.

Root files that shape every project:

- `global.json`: pins the .NET 11 SDK (feature roll-forward) and the Microsoft.Testing.Platform test runner.
- `Directory.Build.props`: `net11.0`, C# 15, nullable and implicit usings on, code style enforced in the build, NuGet lock files on.
- `Directory.Build.targets`: container image defaults for hosts. See the `Template*` placeholders at the top.
- `Directory.GitHooks.targets` (imported by `Directory.Build.targets` and `Directory.Solution.targets`): the target that switches on the commit-message hook at the first build.
- `Directory.Packages.props`: central package versions, with transitive pinning on.
- `.editorconfig`, `.gitattributes`, `.gitignore`: formatting, line endings and ignore rules.

## Build, test, and run

All commands are run from the repository root. Replace `<solution>` with the `.slnx` file's name.

- Restore: `dotnet restore <solution>`
- Build: `dotnet build <solution>`
- Run all tests: `dotnet test --solution <solution>`
- Run a single test project: `dotnet test --project test/<path>/<Project>.csproj`
- Run a project: `dotnet run --project src/<path>/<Project>.csproj`
- Check formatting: `dotnet format <solution> --verify-no-changes`
- Build a host's container image: `dotnet publish src/<path>/<Host>.csproj -c Release /t:PublishContainer`

Restore is locked in CI (`--locked-mode`), so commit each project's `packages.lock.json`. After changing a package reference, run `dotnet restore <solution> --force-evaluate` and commit the updated lock files.

## Conventions

- **Centralized package management.** A `<PackageReference>` in a `.csproj` never carries a `Version`. Versions live in `Directory.Packages.props` as `<PackageVersion>` items. A Claude Code hook blocks the edit otherwise.
- **Formatting.** Run `dotnet format <solution>` before pushing. The pull request check fails when it changes anything.
- **Containers.** A project named `*.Api`, `*.Grpc`, `*.Migrator`, `*.Provisioner`, `*.Web` or `*.Worker` is published as a container image with no setup. Set the placeholder registry values in `Directory.Build.targets` first.
- **Commit messages.** Conventional Commits with a required scope: `type(scope): description`. The scope is a folder directly under `src/` (lower-cased, dots removed) or one of `agents`, `ci`, `deps`, `docs`, `git`, `release`, `solution`, `tests`. The description is lower case throughout with no trailing period, and the first line is at most 72 characters. See [docs/commit-messages.md](docs/commit-messages.md); check a message with `./scripts/lint-commit-message.sh --message '<text>'`.
- **Local files.** Never commit `.DS_Store`, `*.user`, `*.local.json` or `settings.local.json`. A Claude Code hook blocks `git add` and `git commit` that name them.

## Agent skills

Project-local skills are the canonical source for repeated, structure-sensitive tasks. They live under `.agents/skills/`, and `.claude/skills` points at that folder for Claude Code:

- `commit-messages`: changing the commit convention itself: which array in `scripts/lint-commit-message.sh` declares which rule, which scopes are derived from the tree, and which documentation blocks are generated rather than written.
- `dotnet-inspect`: finding evidence for .NET packages, platform libraries, assemblies, APIs, dependencies and version-to-version API changes.
- `skill-creation`: authoring a new skill: where it lives, the frontmatter, and how to register it in the solution, `.claude/settings.json` and this list.
