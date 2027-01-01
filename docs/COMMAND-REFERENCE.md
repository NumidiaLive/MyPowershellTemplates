# Command reference

This page lists every public command exported by MyPowerShellTemplates 2.0.0, including the display-mode UI API, with parameters and examples. Comment-based help is the source of truth at runtime:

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
| `-Template` | No | `Default` | `Default`, `Tui`, `InteractiveTui`, or `InlineTui` |
| `-PSVersion` | No | `5.1` | `5.1` or `7`. Used with `-Template Tui` or `InteractiveTui` |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstFunction -Verb Get -Noun UserData
New-PstFunction -Verb Get -Noun UserData -ComplexityLevel Basic
New-PstFunction -Verb Set -Noun Configuration -ComplexityLevel Moderate
New-PstFunction -Verb Get -Noun UserData -UseGenerator -Complexity Standard
New-PstFunction -Verb Show -Noun BuildMenu -Template Tui -PSVersion 5.1
New-PstFunction -Verb Show -Noun DeployUi -Template InteractiveTui -PSVersion 7
New-PstFunction -Verb Show -Noun DeployInline -Template InlineTui -PSVersion 5.1
```

`Tui` scaffolds a Basic menu-and-progress function. `InteractiveTui` scaffolds the full keyboard-driven function. `InlineTui` scaffolds an inline scrollback function. For a standalone script, use `New-PstTuiScript`.

Template mode copies `Function-Basic.ps1`, `Function-Moderate.ps1`, or `Function-Complex.ps1`. The default is `Complex`, which keeps the previous full-cmdlet template. `-ComplexityLevel` is ignored when `-UseGenerator` or a TUI `-Template` is set. See [POWERSHELL-COMPLEXITY-LEVELS.md](POWERSHELL-COMPLEXITY-LEVELS.md).

## New-PstScript

Creates a PowerShell script from a template or the code generator.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Name` | Yes | | Script file name |
| `-Complexity` | No | `Standard` | Used with `-UseGenerator` |
| `-ComplexityLevel` | No | `Moderate` | Template mode: `Basic`, `Moderate`, or `Complex`. `Complex` copies `Script-Complex.ps1` |
| `-Parameters` | No | `@()` | Generator parameters |
| `-Synopsis` | No | | Generator help synopsis |
| `-UseGenerator` | No | | Use the code generator |
| `-Force` | No | | Overwrite in automation scenarios |
| `-IncludeProjectLayout` | No | | Create a project layout |
| `-IncludeTests` | No | | Write a Pester test file |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstScript -Name DailyMaintenance
New-PstScript -Name QuickCheck -ComplexityLevel Basic
New-PstScript -Name DataProcessor -ComplexityLevel Complex
New-PstScript -Name DataProcessor -UseGenerator -Complexity Standard
```

## New-PstTuiScript

Scaffolds a self-contained TUI script that does not import MyPowerShellTemplates at runtime.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Name` | Yes | | File name without `.ps1` |
| `-Path` | No | current location | Destination directory |
| `-Template` | No | `Basic` | `Basic` (menu and progress), `Interactive` (checkbox, spinner, input, restore), or `Inline` (scrollback spinner, progress, menu, checkbox) |
| `-PSVersion` | No | `5.1` | `5.1` or `7` |
| `-Force` | No | | Overwrite an existing file |
| `-WhatIf` | No | | Show the target path and write nothing |

```powershell
New-PstTuiScript -Name BuildMenu -Template Basic -PSVersion 5.1
New-PstTuiScript -Name DeployUi -Template Interactive -PSVersion 7 -Path ./scripts
New-PstTuiScript -Name DeployInline -Template Inline -PSVersion 5.1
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

Opens a numbered console menu of template commands, prompts for parameters, and runs the selected command. The 1.x alias `Open-PstGuiFunctionSelector` is removed in 2.0.0.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Inline` | No | | Use an arrow-key menu in the current scrollback. The default numbered menu is unchanged |

It cannot run in automation or CI mode.

The menu includes `New-PstFunction`, `New-PstScript`, `New-PstTuiScript`, and `New-PstModule`. It excludes `Show-PstTuiShowcase`, `Get-PstAutomationMode`, `Set-PstAutomationMode`, `New-PstModuleManifest`, and the selector itself.

```powershell
Open-PstTuiFunctionSelector
Open-PstTuiFunctionSelector -Inline
```

## Show-PstTuiShowcase

Opens an interactive gallery of TUI widgets. Non-interactive or redirected hosts print a short message and return.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Style` | No | `Auto` | `Terminal`, `Classic`, `Modern`, or `Auto`. `Auto` selects Terminal |
| `-Mode` | No | `Fullscreen` | `Fullscreen` takes over the screen. `Inline` draws in the current scrollback |
| `-Demo` | No | | Jump to one demo. Fullscreen names are listed by `-ListDemos`. Inline names are listed by `-ListDemos -Mode Inline` |
| `-ListDemos` | No | | Write demo objects (`Name`, `Description`, `Widget`) and return |
| `-Ascii` | No | | Force ASCII boxes, progress bars, and spinner frames |

```powershell
Show-PstTuiShowcase -ListDemos
Show-PstTuiShowcase
Show-PstTuiShowcase -Style Classic -Demo Progress
Show-PstTuiShowcase -Demo Spinner -Ascii
Show-PstTuiShowcase -Mode Inline
Show-PstTuiShowcase -Mode Inline -ListDemos
```

See [TUI-DEVELOPMENT.md](TUI-DEVELOPMENT.md), [TUI-RENDERING.md](TUI-RENDERING.md), and [INLINE-GALLERY.md](INLINE-GALLERY.md).

## Read-PstInlineMenu

Arrow-key selection menu that prints only the menu lines and collapses them when done.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Item` | Yes | | Menu labels |
| `-Title` | No | `Select an item` | Heading above the items |
| `-StartIndex` | No | `0` | Initially selected item |

```powershell
Read-PstInlineMenu -Item @('Build', 'Test', 'Quit') -Title 'Actions'
```

## Read-PstInlineCheckbox

Multi-select checkbox list in the current scrollback.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Item` | Yes | | Checkbox labels |
| `-Checked` | No | all `$false` | Initial ticks |
| `-Title` | No | `Select items` | Heading above the items |

```powershell
Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false)
```

## Read-PstInlineConfirm

Yes/No confirm in the current scrollback.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Prompt` | Yes | | Question text |
| `-DefaultYes` | No | | Start on Yes, and return Yes in non-interactive fallback |

```powershell
Read-PstInlineConfirm -Prompt 'Continue?'
```

## Read-PstInlineRadio

Single-select radio list in the current scrollback.

```powershell
Read-PstInlineRadio -Item @('Stable', 'Preview') -Title 'Channel'
```

## Read-PstInlineInput

Text input that rewrites one prompt block. `-Validate` receives the text and returns `$true` when it is valid. Non-interactive hosts return `-Default`.

```powershell
Read-PstInlineInput -Prompt 'Module name' -Default 'MyModule'
```

## Show-PstInlineMessage

Info, warning, or error box. `-Kind` is `Info`, `Warn`, or `Error`.

```powershell
Show-PstInlineMessage -Message 'Settings saved.' -Kind Info
```

## Show-PstInlineTable

Boxed table in the current scrollback. Returns the original rows.

```powershell
Show-PstInlineTable -InputObject $rows -Property Name, Amount
```

## Write-PstInlineSpinner

Single-line in-place spinner.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Label` | No | `Working...` | Status text |
| `-DurationMilliseconds` | No | `1200` | Animation length when `-ScriptBlock` is omitted |
| `-ScriptBlock` | No | | Work to run while the busy line is shown |
| `-Ascii` | No | | Force ASCII frames |

```powershell
Write-PstInlineSpinner -Label 'Restoring packages'
```

## Write-PstInlineProgress

Single-line in-place progress bar. Call it as work advances.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Percent` | Yes | | `0` to `100` |
| `-Label` | No | | Text before the bar |
| `-Completed` | No | | Finish the line even below 100 |
| `-Ascii` | No | | Force the classic ASCII bar |

```powershell
0..10 | ForEach-Object { Write-PstInlineProgress -Percent ($_ * 10) -Label 'Copying' }
```

## Measure-PstTuiRender

Benchmarks fullscreen versus inline render and key-response cost.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Iterations` | No | `12` | Timed samples per measurement |

```powershell
Measure-PstTuiRender
```

See [TUI-RENDERING.md](TUI-RENDERING.md).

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

## Get-PstUiCapability

Reports whether the host is interactive and which display mode the UI helpers recommend.

```powershell
Get-PstUiCapability
```

## Read-PstUiMenu

Prompts for one choice. `-DisplayMode Auto` uses `Get-PstUiCapability`. Non-interactive hosts return `-DefaultIndex`.

| Parameter | Required | Default | Notes |
| --- | --- | --- | --- |
| `-Item` | Yes | | Menu labels |
| `-Title` | No | `Select an item` | Heading |
| `-DisplayMode` | No | `Auto` | `Auto`, `Cli`, `Inline`, or `Fullscreen` |
| `-DefaultIndex` | No | `0` | Returned when the host is not interactive |
| `-NonInteractive` | No | | Force the default path |

```powershell
Read-PstUiMenu -Item @('Build', 'Test', 'Quit') -DisplayMode Inline
```

## Read-PstUiCheckbox

Multi-select prompt with the same display modes. Non-interactive hosts keep `-Checked` defaults.

```powershell
Read-PstUiCheckbox -Item @('Public', 'Tests') -Checked @($true, $false) -DisplayMode Cli
```

## Read-PstUiConfirm

Yes/No prompt. Non-interactive hosts return `$false` unless `-DefaultYes` is set.

```powershell
Read-PstUiConfirm -Prompt 'Continue?' -DisplayMode Auto
```

## Read-PstUiRadio

Single-select prompt with the same display modes as `Read-PstUiMenu`. Non-interactive hosts return `-DefaultIndex`.

```powershell
Read-PstUiRadio -Item @('Stable', 'Preview') -DisplayMode Inline
```

## Read-PstUiInput

Text input. Non-interactive hosts return `-Default`.

```powershell
Read-PstUiInput -Prompt 'Module name' -Default 'MyModule' -DisplayMode Inline
```

## Show-PstUiMessage

Info, warning, or error message. Non-interactive hosts write plain text.

```powershell
Show-PstUiMessage -Message 'Settings saved.' -Kind Info -DisplayMode Auto
```

## Show-PstUiList

Displays a list and returns the same items. Non-interactive hosts write plain text.

```powershell
Show-PstUiList -Item @('Accounts', 'Budgets') -Title 'Modules'
```

## Show-PstUiTable

Displays objects as a table and returns the original rows.

```powershell
Show-PstUiTable -InputObject $rows -Property Name, Amount
```

## Write-PstUiSpinner

Busy indicator. Returns a status object. Non-interactive hosts write one plain done line.

```powershell
Write-PstUiSpinner -Label 'Loading' -DisplayMode Inline
```

## Write-PstUiProgress

Determinate progress. Returns a status object.

```powershell
Write-PstUiProgress -Percent 40 -Label 'Copying' -DisplayMode Inline
```

See [COMPATIBILITY.md](COMPATIBILITY.md) for the 1.x SemVer promise and RequiredModule pin.
