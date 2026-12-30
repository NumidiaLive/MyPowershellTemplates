# Command reference

This page lists every public command exported by MyPowerShellTemplates 1.6.0, with parameters and examples. Comment-based help is the source of truth at runtime:

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
Get-Command -Module MyPowerShellTemplates
Get-Help Show-PstTuiShowcase -Full
```

Common parameters such as `-Verbose`, `-Debug`, and `-ErrorAction` are omitted below. Commands that support `ShouldProcess` also accept `-WhatIf` and `-Confirm`.

## New-PstFunction

Creates a PowerShell function from a template, the intelligent code generator, or a TUI template.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Verb` | Yes | | Approved verb |
| `-Noun` | Yes | | Alphanumeric noun |
| `-Complexity` | No | `Standard` | `Basic`, `Standard`, or `Advanced`. Used with `-UseGenerator` |
| `-ComplexityLevel` | No | `Complex` | Legacy template mode: `Basic`, `Moderate`, or `Complex` |
| `-Parameters` | No | `@()` | Generator parameter names or hashtables |
| `-Synopsis` | No | | Generator help synopsis |
| `-UseGenerator` | No | | Use the code generator instead of a file template |
| `-Force` | No | | Overwrite in automation scenarios |
| `-IncludeProjectLayout` | No | | Create `src/`, `tests/`, and `docs/` |
| `-IncludeTests` | No | | Write a Pester test file |
| `-Template` | No | `Default` | `Default`, `Tui`, or `InteractiveTui` |
| `-PSVersion` | No | `5.1` | `5.1` or `7`. Used with `-Template Tui` or `InteractiveTui` |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstFunction -Verb Get -Noun UserData
New-PstFunction -Verb Get -Noun UserData -UseGenerator -Complexity Standard
New-PstFunction -Verb Show -Noun BuildMenu -Template Tui -PSVersion 5.1
New-PstFunction -Verb Show -Noun DeployUi -Template InteractiveTui -PSVersion 7
```

`Tui` scaffolds a Basic menu-and-progress function. `InteractiveTui` scaffolds the full keyboard-driven function. For a standalone script, use `New-PstTuiScript`.

## New-PstScript

Creates a PowerShell script from a template or the code generator.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Name` | Yes | | Script file name |
| `-Complexity` | No | `Standard` | Used with `-UseGenerator` |
| `-ComplexityLevel` | No | `Moderate` | Legacy template mode |
| `-Parameters` | No | `@()` | Generator parameters |
| `-Synopsis` | No | | Generator help synopsis |
| `-UseGenerator` | No | | Use the code generator |
| `-Force` | No | | Overwrite in automation scenarios |
| `-IncludeProjectLayout` | No | | Create a project layout |
| `-IncludeTests` | No | | Write a Pester test file |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstScript -Name DailyMaintenance
New-PstScript -Name DataProcessor -UseGenerator -Complexity Standard
```

## New-PstTuiScript

Scaffolds a self-contained TUI script that does not import MyPowerShellTemplates at runtime.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Name` | Yes | | File name without `.ps1` |
| `-Path` | No | current location | Destination directory |
| `-Template` | No | `Basic` | `Basic` (menu and progress) or `Interactive` (checkbox, spinner, input, restore) |
| `-PSVersion` | No | `5.1` | `5.1` or `7` |
| `-Force` | No | | Overwrite an existing file |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstTuiScript -Name BuildMenu -Template Basic -PSVersion 5.1
New-PstTuiScript -Name DeployUi -Template Interactive -PSVersion 7 -Path ./scripts
New-PstTuiScript -Name BuildMenu -WhatIf
```

See [TUI-DEVELOPMENT.md](TUI-DEVELOPMENT.md).

## New-PstModule

Scaffolds a PowerShell module from the zip template or the code generator.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Path` | No | current location | Destination path. Must be empty if it already exists |
| `-Complexity` | No | `Standard` | Used with `-UseGenerator` |
| `-UseGenerator` | No | | Generate the `.psm1` content |
| `-IncludeProjectLayout` | No | | Place the module under `src/` with tests and docs |
| `-GenerateDocs` | No | | Write README content for the chosen complexity |
| `-WhatIf` | No | | Show planned file operations |

```powershell
New-PstModule -Path ./modules/MyNewModule
New-PstModule -Path ./modules/MyModule -UseGenerator -Complexity Standard
```

## New-PstModuleManifest

Scans a Public folder and writes a module manifest. Default paths target **this** module, so a default run can rewrite `MyPowerShellTemplates.psm1` and `.psd1`. `Open-PstTuiFunctionSelector` does not offer this command.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-PublicFolderPath` | No | this module's Public folder | Folder of `.ps1` function files |
| `-ManifestPath` | No | this module root | Directory that contains the root module |
| `-RootModule` | No | this module's root name | Root module file name without extension |
| `-WhatIf` | No | | Show planned writes |

```powershell
New-PstModuleManifest -PublicFolderPath ./MyModule/Public -ManifestPath ./MyModule -RootModule MyModule
```

## Open-PstTuiFunctionSelector

Opens a numbered console menu of template commands, prompts for parameters, and runs the selected command. The compatibility alias `Open-PstGuiFunctionSelector` launches the same TUI.

This command has no parameters. It cannot run in automation or CI mode.

The menu includes `New-PstFunction`, `New-PstScript`, `New-PstTuiScript`, and `New-PstModule`. It excludes `Show-PstTuiShowcase`, `Get-PstAutomationMode`, `Set-PstAutomationMode`, `New-PstModuleManifest`, and the selector itself.

```powershell
Open-PstTuiFunctionSelector
Open-PstGuiFunctionSelector
```

## Show-PstTuiShowcase

Opens an interactive gallery of TUI widgets. Non-interactive or redirected hosts print a short message and return.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Style` | No | `Auto` | `Terminal`, `Classic`, `Modern`, or `Auto`. `Auto` selects Terminal |
| `-Demo` | No | | Jump to one demo: `Menu`, `SubMenu`, `Checkbox`, `Radio`, `Progress`, `Spinner`, `Table`, `Input`, `Confirm`, `Message`, `StatusBar`, `Theme` |
| `-ListDemos` | No | | Write demo objects (`Name`, `Description`, `Widget`) and return |
| `-Ascii` | No | | Force ASCII boxes, progress bars, and spinner frames |

```powershell
Show-PstTuiShowcase -ListDemos
Show-PstTuiShowcase
Show-PstTuiShowcase -Style Classic -Demo Progress
Show-PstTuiShowcase -Demo Spinner -Ascii
```

See [TUI-DEVELOPMENT.md](TUI-DEVELOPMENT.md).

## Get-PstAutomationMode

Returns whether automation mode is active.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Detailed` | No | | Return detection reasons and environment values |

```powershell
Get-PstAutomationMode
Get-PstAutomationMode -Detailed
```

## Set-PstAutomationMode

Enables or disables automation mode so template commands skip interactive prompts.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Enabled` | Yes | | `$true` or `$false` |
| `-PassThru` | No | | Return the mode after setting it |
| `-WhatIf` | No | | Show the planned change |

```powershell
Set-PstAutomationMode -Enabled $true
Set-PstAutomationMode -Enabled $false -PassThru
```
