# Compatibility and SemVer

This page is the compatibility promise for consumers such as MyBudgetPowerShellModule and MyBudgetPowerShellModule.GUI.

Related reading:

- [COMMAND-REFERENCE.md](COMMAND-REFERENCE.md) — public commands
- [RELEASE-GUIDE.md](RELEASE-GUIDE.md) — how versions are bumped and published
- [TUI-RENDERING.md](TUI-RENDERING.md) — fullscreen versus inline drawing

## Current module version

The published Gallery version on `main` is **1.6.0**. The display-mode UI API on this branch is intended for **1.7.0**. Feature work on `dev` keeps `ModuleVersion` at 1.6.0 until the release-prep pull request bumps it, as described in [RELEASE-GUIDE.md](RELEASE-GUIDE.md).

## Stable UI API

These exported commands are the supported consumer surface for display mode:

| Command | Purpose |
| --- | --- |
| `Get-PstUiCapability` | Host capabilities and recommended mode |
| `Read-PstUiMenu` | Single choice |
| `Read-PstUiCheckbox` | Multi-select |
| `Read-PstUiConfirm` | Yes/No |
| `Read-PstUiRadio` | Single-select radio list |
| `Read-PstUiInput` | Text input |
| `Show-PstUiMessage` | Info, warning, or error message |
| `Show-PstUiList` | List display |
| `Show-PstUiTable` | Table display |
| `Write-PstUiSpinner` | Busy indicator |
| `Write-PstUiProgress` | Determinate progress |

Each prompt or display command accepts `-DisplayMode Auto|Cli|Inline|Fullscreen` and `-NonInteractive`.

The inline helpers (`Read-PstInlineMenu`, `Read-PstInlineRadio`, `Read-PstInlineCheckbox`, `Read-PstInlineConfirm`, `Read-PstInlineInput`, `Write-PstInlineSpinner`, `Write-PstInlineProgress`, `Show-PstInlineTable`, `Show-PstInlineMessage`) remain exported. The display-mode commands call the matching inline helper when `-DisplayMode Inline` is selected. `Show-PstUiTable -DisplayMode Inline` still writes the plain consumer table.

## SemVer promise

Within **1.x**:

- The exported UI API above stays backward compatible
- New optional parameters may be added
- Existing parameter names, return types, and non-interactive defaults stay the same
- Breaking changes to this UI API happen only in **2.0.0**

Importing the module emits nothing on the success stream. That is part of the 1.x contract so a GUI can parse JSON from a RequiredModule consumer.

## How to pin

After 1.7.0 is published, pin the first UI-API release and stay on 1.x:

```powershell
RequiredModules = @(
    @{
        ModuleName    = 'MyPowerShellTemplates'
        ModuleVersion = '1.7.0'
        MaximumVersion = '1.99.99'
    }
)
```

`ModuleVersion` is the minimum. `MaximumVersion` keeps the consumer on 1.x until a planned 2.0 migration.

## Non-interactive behaviour

A session is interactive when a real console is attached and stdin/stdout are not redirected. That includes Windows Terminal, conhost, VS Code, Cursor, and `-NoExit -Command` launches.

Treat the session as non-interactive only when stdin or stdout is redirected, CI is set (`CI`, `GITHUB_ACTIONS`, or `TF_BUILD`), PowerShell was started with `-NonInteractive`, or the host is not a console host.

`-Command` alone does not make the session non-interactive. `pwsh -NoProfile -Command "..."` with captured or redirected output is non-interactive because the streams are redirected.

When the session is non-interactive:

- UI helpers do not call `[Console]::ReadKey`
- UI helpers do not emit ANSI or VT sequences
- Prompts return the documented default (`-DefaultIndex`, checkbox defaults, or confirm `$false` unless `-DefaultYes`)
- Display helpers write plain text to the host and return the original objects
