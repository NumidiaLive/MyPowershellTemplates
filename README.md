# MyPowerShellTemplates

PowerShell module development toolkit focused on template generation, module scaffolding, testing, and maintainable PowerShell practices.

## Quick Start

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
```

## Documentation

- [Documentation Hub](docs/README.md)
- [Testing Guide](docs/TESTING-GUIDE.md)
- [Release Guide](docs/RELEASE-GUIDE.md)
- [Release Status](docs/RELEASE-STATUS.md)
- [Linux Setup](docs/LINUX-SETUP.md)
- [Version Control Flow](docs/VERSION-CONTROL-FLOW.md)
- [Interactive TUI examples](docs/INTERACTIVE-TUI.md)
- [TUI development guide](docs/TUI-DEVELOPMENT.md)

## Functions

- `New-PstFunction` — generate a function from a template, the code generator, or a TUI template (`-Template Tui|InteractiveTui`)
- `New-PstScript` — generate a script from a template or the code generator
- `New-PstTuiScript` — scaffold a self-contained TUI script (`-Template Basic|Interactive`, `-PSVersion 5.1|7`)
- `New-PstModule` — scaffold a module
- `New-PstModuleManifest` — generate a module manifest
- `Open-PstTuiFunctionSelector` — numbered console menu of template commands (`Open-PstGuiFunctionSelector` alias)
- `Show-PstTuiShowcase` — interactive widget gallery (`-Style Classic|Modern|Auto`, `-Demo`, `-ListDemos`)
- `Get-PstAutomationMode` / `Set-PstAutomationMode` — automation environment detection

## Repository Layout

- `src/` source module code
- `tests/` Pester tests
- `docs/` project documentation
- `Examples/` runnable samples that are not part of the Gallery module
- `Scripts/` utility and automation scripts
- `.github/` CI/CD workflows

## Contribution and Releases

- [Contributing](CONTRIBUTING.md)
- [Changelog](CHANGELOG.md)
