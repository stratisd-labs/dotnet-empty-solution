# .NET Empty Solution Template

An empty .NET solution template for quickly starting new projects.

## Features

- New `.slnx` solution file format
- Supports multiple projects
- .NET 11 SDK pinned in `global.json` (feature roll-forward, Microsoft.Testing.Platform test runner), C# 15
- Central NuGet package management that can also pin transitive dependencies, and NuGet lock files for reproducible restores
- Global project configuration files
- `.editorconfig` for consistent coding style, `.gitattributes` for LF line endings and `.gitignore` for ignoring common files
- Container defaults: any project named `*.Api`, `*.Grpc`, `*.Migrator`, `*.Provisioner`, `*.Web` or `*.Worker` can be published as a container image with no setup
- Pull request workflows that run the tests and check formatting, using the SDK pinned in `global.json`
- Commit messages checked against Conventional Commits with a required scope, locally and on every pull request
- Claude Code setup: allowed commands, guards against pinned package versions and committed local files, a status line, the Rider and Aspire MCP servers, Microsoft Learn search, project skills, and `AGENTS.md`
- Claude and Claude code review GitHub workflows

## After creating a project

1. **Container placeholders.** In `Directory.Build.targets`, set the four `Template*` properties at the top: the registry, the registry namespace (`<owner>/<project>`), the image source (your repository URL) and the image vendor. They ship as `your-github-username/your-project`, `https://github.com/your-github-username/your-repository` and `Your Company`. Images are named `<registry>/<namespace>/<project-name>`, lowercased with dots turned into dashes (`Orders.Api` becomes `orders-api`). Set `<IsContainerHost>false</IsContainerHost>` in a project to opt out, or `true` to opt in a project with another name.
2. **Owners.** Replace `@your-github-username` in `.github/CODEOWNERS`.
3. **Lock files.** The first restore of a new project writes its `packages.lock.json`. Commit it: CI restores with `--locked-mode` and fails without it.

## Pull request checks

- `tests-on-pr.yml` restores (locked), builds in Release and runs every test project under `test/`. With no test projects it still restores and builds, and skips the tests.
- `format-on-pr.yml` runs `dotnet format` over the solution and fails when it changes anything, and fails for a byte-order mark in a `.cs` or `.json` file. Run `dotnet format <solution>` locally before you push. Optionally add a `FORMAT_GITHUB_PAT` repository secret (a token that can push to the repository): then an unformatted pull request gets the fix committed to its branch for you.
- Both use `.github/actions/setup-dotnet`, which installs the SDK pinned in `global.json` and caches NuGet packages.

## Commit messages

Commits follow `type(scope): description`, for example `feat(orders): accept a display name`. The scope is required and must be a folder directly under `src/` (lower-cased, dots removed) or one of `agents`, `ci`, `deps`, `docs`, `git`, `release`, `solution` and `tests`. The full rules, the scope table and examples are in [docs/commit-messages.md](docs/commit-messages.md), which is generated from `scripts/lint-commit-message.sh`.

- **Locally**, a `commit-msg` hook in `.githooks/` rejects a bad message. The first build of the solution in a clone switches it on (`git config core.hooksPath .githooks`), and never does so in CI. Build with `-p:EnableGitHooks=false` to keep it off, or run the `git config` line yourself before your first build.
- **On every pull request**, the *Commit messages* workflow lints each commit against the base branch and checks that the docs page matches the script. After changing a rule, run `./scripts/lint-commit-message.sh --write-docs` and commit the result.

## Claude Code

`AGENTS.md` is the guide agents read first (`CLAUDE.md` points to it). The project settings in `.claude/settings.json`:

- allow the routine `dotnet` commands, read-only `git` commands and file search, and Microsoft Learn search, without asking;
- block adding a `Version` to a `<PackageReference>` in a `.csproj` (versions belong in `Directory.Packages.props`), and `git add` or `git commit` of `.DS_Store`, `*.user`, `*.local.json` and `settings.local.json`;
- show a status line with the model, branch, folder, cost, lines changed and a warning when the context runs long.

`.mcp.json` registers the Aspire MCP server (needs the `aspire` CLI) and the Rider MCP server. **Rider's MCP server listens on a fixed local port**, and `.mcp.json` points at `127.0.0.1:64482`. On another machine it only connects if Rider uses that port: change the URL in `.mcp.json` to match yours (Rider shows it under Settings, Tools, MCP Server).

Project skills live in `.agents/skills/`, and `.claude/skills` is a symlink to that folder: `commit-messages`, `dotnet-inspect` and `skill-creation`.

### Claude on GitHub

Two workflows let Claude work on and review pull requests. Both stay inert until you set them up:

1. Install the [Claude GitHub App](https://github.com/apps/claude) on the repository.
2. Add **one** repository secret: `ANTHROPIC_API_KEY`, or `CLAUDE_CODE_OAUTH_TOKEN` (from `claude setup-token`). Never commit either.
3. Set the repository variable `CLAUDE_GITHUB_USER` to the GitHub account Claude acts as. Optionally add the secret `CLAUDE_GITHUB_PAT`, a fine-grained token of that account, so replies, commits and pull requests come from it instead of `claude[bot]`.

- `claude.yml` answers `@<account>` mentions, issues assigned to the account and issues with the `claude` label. It restores and builds the solution, follows `AGENTS.md`, and pushes to a `claude/...` branch.
- `claude-code-review.yml` reviews a pull request when you request a review from the account, assign the pull request to it, or comment `@<account> review`. The review loads `AGENTS.md` and the matching skills, and ends as an approval or a request for changes.
