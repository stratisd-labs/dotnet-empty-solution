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

## After creating a project

1. **Container placeholders.** In `Directory.Build.targets`, set the four `Template*` properties at the top: the registry, the registry namespace (`<owner>/<project>`), the image source (your repository URL) and the image vendor. They ship as `your-github-username/your-project`, `https://github.com/your-github-username/your-repository` and `Your Company`. Images are named `<registry>/<namespace>/<project-name>`, lowercased with dots turned into dashes (`Orders.Api` becomes `orders-api`). Set `<IsContainerHost>false</IsContainerHost>` in a project to opt out, or `true` to opt in a project with another name.
2. **Owners.** Replace `@your-github-username` in `.github/CODEOWNERS`.
3. **Lock files.** The first restore of a new project writes its `packages.lock.json`. Commit it: CI restores with `--locked-mode` and fails without it.

## Pull request checks

- `tests-on-pr.yml` restores (locked), builds in Release and runs every test project under `test/`. With no test projects it still restores and builds, and skips the tests.
- `format-on-pr.yml` runs `dotnet format` over the solution and fails when it changes anything, and fails for a byte-order mark in a `.cs` or `.json` file. Run `dotnet format <solution>` locally before you push. Optionally add a `FORMAT_GITHUB_PAT` repository secret (a token that can push to the repository): then an unformatted pull request gets the fix committed to its branch for you.
- Both use `.github/actions/setup-dotnet`, which installs the SDK pinned in `global.json` and caches NuGet packages.
