# Contributing to MyPowerShellTemplates

Thank you for considering contributing to MyPowerShellTemplates.

## Branching

- `main` is the protected production branch.
- Day-to-day work lands on `dev`.
- Create a feature branch from `dev` and open a pull request into `dev`.
- `dev` → `main` is a reviewed release pull request. Only the owner merges to
  `main`, and that merge always uses **Create a merge commit**.

See [docs/VERSION-CONTROL-FLOW.md](docs/VERSION-CONTROL-FLOW.md) and
[docs/RELEASE-GUIDE.md](docs/RELEASE-GUIDE.md).

## Directory structure

```
MyPowerShellTemplates/
├── src/MyPowerShellTemplates/   # Module source of truth
│   ├── Public/                  # Exported functions
│   ├── Private/                 # Internal helpers
│   └── Resources/               # Samples and other assets
├── tests/                       # Pester tests
├── docs/                        # Documentation
├── Examples/                    # Repo samples, not in the Gallery package
├── Scripts/                     # Utility scripts
└── .github/                     # Workflows and templates
```

Edit files in `src/`. Do not edit `build/`; `build.ps1` regenerates it.

## Development workflow

```powershell
git clone https://github.com/NumidiaLive/MyPowershellTemplates.git
cd MyPowershellTemplates
git checkout dev
git pull --ff-only origin dev
git checkout -b feature/your-feature-name

Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
./build.ps1
```

Then push the branch and open a pull request into `dev`:

```bash
git push -u origin feature/your-feature-name
gh pr create --base dev --head feature/your-feature-name
```

## Coding standards

- Use approved PowerShell verbs and `Verb-Noun` names
- Add comment-based help for public functions
- Keep PSScriptAnalyzer **errors** at zero (`PSScriptAnalyzerSettings.psd1`)
- Add or update Pester tests for behavior changes
- Use `Join-Path` and `$TestDrive` in tests

## Reporting issues

Use GitHub Issues:

- Bug report
- Feature request

Report security problems privately as described in [SECURITY.md](SECURITY.md).
Do not open a public issue for a vulnerability.

## Additional resources

- [Command reference](docs/COMMAND-REFERENCE.md)
- [Testing Guide](docs/TESTING-GUIDE.md)
- [Release Guide](docs/RELEASE-GUIDE.md)
- [Public readiness](docs/PUBLIC-READINESS.md)

Repository: https://github.com/NumidiaLive/MyPowershellTemplates
