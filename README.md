# MyPowerShellTemplates

[![CI](https://github.com/NumidiaLive/MyPowershellTemplates/actions/workflows/ci-cd.yml/badge.svg?branch=main)](https://github.com/NumidiaLive/MyPowershellTemplates/actions/workflows/ci-cd.yml)
[![PowerShell Gallery Version](https://img.shields.io/powershellgallery/v/MyPowerShellTemplates)](https://www.powershellgallery.com/packages/MyPowerShellTemplates)
[![PowerShell Gallery Downloads](https://img.shields.io/powershellgallery/dt/MyPowerShellTemplates)](https://www.powershellgallery.com/packages/MyPowerShellTemplates)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/NumidiaLive/MyPowershellTemplates/badge)](https://scorecard.dev/viewer/?uri=github.com/NumidiaLive/MyPowershellTemplates)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](LICENSE)

PowerShell module development toolkit focused on template generation, module scaffolding, testing, and maintainable PowerShell practices.

2.0.0 adds a faster fullscreen TUI, an inline scrollback gallery, and a display-mode UI API that stays quiet on import and safe when output is redirected. See [docs/MIGRATION-2.0.md](docs/MIGRATION-2.0.md) before upgrading from 1.x.

The CI, Scorecard, and Gallery badges populate after the matching public workflows and Gallery metadata are available. Scorecard publishing and code scanning alerts require a public repository. See [docs/PUBLIC-READINESS.md](docs/PUBLIC-READINESS.md).

Current module version: **2.0.0**

## Quick Start

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
Get-Command -Module MyPowerShellTemplates
```

## Documentation

- [Documentation Hub](docs/README.md)
- [Command reference](docs/COMMAND-REFERENCE.md)
- [Testing Guide](docs/TESTING-GUIDE.md)
- [Release Guide](docs/RELEASE-GUIDE.md)
- [Release Status](docs/RELEASE-STATUS.md)
- [Public readiness](docs/PUBLIC-READINESS.md)
- [Security policy](SECURITY.md)
- [Linux Setup](docs/LINUX-SETUP.md)
- [Version Control Flow](docs/VERSION-CONTROL-FLOW.md)
- [Interactive TUI examples](docs/INTERACTIVE-TUI.md)
- [TUI development guide](docs/TUI-DEVELOPMENT.md)
- [Fullscreen and inline TUI rendering](docs/TUI-RENDERING.md)
- [Compatibility and SemVer](docs/COMPATIBILITY.md)
- [Migrating to 2.0](docs/MIGRATION-2.0.md)
- [Inline gallery](docs/INLINE-GALLERY.md)
- [Complexity levels](docs/POWERSHELL-COMPLEXITY-LEVELS.md)

## Functions

| Command | Purpose | Parameters |
| --- | --- | --- |
| `New-PstFunction` | Generate a function from a template, the code generator, or a TUI template | `-Verb`, `-Noun`, `-Complexity`, `-ComplexityLevel`, `-Parameters`, `-Synopsis`, `-UseGenerator`, `-Force`, `-IncludeProjectLayout`, `-IncludeTests`, `-Template Default\|Tui\|InteractiveTui\|InlineTui`, `-PSVersion 5.1\|7`, `-WhatIf` |
| `New-PstScript` | Generate a script from a template or the code generator | `-Name`, `-Complexity`, `-ComplexityLevel`, `-Parameters`, `-Synopsis`, `-UseGenerator`, `-Force`, `-IncludeProjectLayout`, `-IncludeTests`, `-WhatIf` |
| `New-PstTuiScript` | Scaffold a self-contained TUI script | `-Name`, `-Path`, `-Template Basic\|Interactive\|Inline`, `-PSVersion 5.1\|7`, `-Force`, `-WhatIf` |
| `New-PstModule` | Scaffold a module | `-Path`, `-Complexity`, `-UseGenerator`, `-IncludeProjectLayout`, `-GenerateDocs`, `-WhatIf` |
| `New-PstModuleManifest` | Generate a module manifest | `-PublicFolderPath`, `-ManifestPath`, `-RootModule`, `-WhatIf` |
| `Open-PstTuiFunctionSelector` | Numbered console menu of template commands | `-Inline` |
| `Show-PstTuiShowcase` | Interactive widget gallery | `-Style Terminal\|Classic\|Modern\|Auto`, `-Mode Fullscreen\|Inline`, `-Demo`, `-ListDemos`, `-Ascii` |
| `Read-PstInlineMenu` | Arrow-key menu in the current scrollback | `-Item`, `-Title`, `-StartIndex` |
| `Read-PstInlineCheckbox` | Multi-select checkbox list in the current scrollback | `-Item`, `-Checked`, `-Title` |
| `Read-PstInlineConfirm` | Yes/No confirm in the current scrollback | `-Prompt`, `-DefaultYes` |
| `Write-PstInlineSpinner` | Single-line in-place spinner | `-Label`, `-DurationMilliseconds`, `-ScriptBlock`, `-Ascii` |
| `Write-PstInlineProgress` | Single-line in-place progress bar | `-Percent`, `-Label`, `-Completed`, `-Ascii` |
| `Measure-PstTuiRender` | Benchmark fullscreen versus inline render cost | `-Iterations` |
| `Get-PstUiCapability` | Host UI capabilities and recommended display mode | none |
| `Read-PstUiMenu` | Display-mode menu | `-Item`, `-Title`, `-DisplayMode Auto\|Cli\|Inline\|Fullscreen`, `-DefaultIndex`, `-NonInteractive` |
| `Read-PstUiCheckbox` | Display-mode multi-select | `-Item`, `-Checked`, `-Title`, `-DisplayMode`, `-NonInteractive` |
| `Read-PstUiConfirm` | Display-mode yes/no | `-Prompt`, `-DisplayMode`, `-DefaultYes`, `-NonInteractive` |
| `Show-PstUiList` | Display-mode list | `-Item`, `-Title`, `-DisplayMode`, `-NonInteractive` |
| `Show-PstUiTable` | Display-mode table | `-InputObject`, `-Property`, `-Title`, `-DisplayMode`, `-NonInteractive` |
| `Write-PstUiSpinner` | Display-mode spinner | `-Label`, `-DisplayMode`, `-DurationMilliseconds`, `-ScriptBlock`, `-Ascii`, `-NonInteractive` |
| `Write-PstUiProgress` | Display-mode progress | `-Percent`, `-Label`, `-DisplayMode`, `-Completed`, `-Ascii`, `-NonInteractive` |
| `Get-PstAutomationMode` | Read automation environment detection | `-Detailed` |
| `Set-PstAutomationMode` | Override automation environment detection | `-Enabled`, `-PassThru`, `-WhatIf` |

### Examples

```powershell
New-PstFunction -Verb Get -Noun UserData
New-PstFunction -Verb Get -Noun UserData -ComplexityLevel Basic
New-PstScript -Name DailyMaintenance -ComplexityLevel Moderate
New-PstFunction -Verb Show -Noun BuildMenu -Template InteractiveTui -PSVersion 7
New-PstTuiScript -Name DeployUi -Template Interactive -PSVersion 7 -Path ./scripts
Show-PstTuiShowcase -ListDemos
Show-PstTuiShowcase -Style Classic -Demo Progress
Show-PstTuiShowcase -Mode Inline
Measure-PstTuiRender
Open-PstTuiFunctionSelector
Open-PstTuiFunctionSelector -Inline
Get-PstUiCapability
Read-PstUiMenu -Item @('Build', 'Test', 'Quit') -DisplayMode Auto
```

See [docs/COMMAND-REFERENCE.md](docs/COMMAND-REFERENCE.md) for parameter details and more examples.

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
