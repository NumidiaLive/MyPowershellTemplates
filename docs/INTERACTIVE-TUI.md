# Interactive retro TUI examples

These examples are **repo samples**, not public module functions. They are not exported by the module, are not copied into `build/MyPowerShellTemplates`, and are not published to the PowerShell Gallery. The public TUI commands in 1.6.0 are `Show-PstTuiShowcase`, `New-PstTuiScript`, and `New-PstFunction -Template Tui|InteractiveTui`.

They present an old-school, pre-GUI terminal UI (DOS / Turbo Vision / ncurses style) that you drive with the keyboard. Both scripts browse the module's **current** public template functions.

The module now also ships a reusable TUI layer, `Show-PstTuiShowcase`, and `New-PstTuiScript`. See [TUI-DEVELOPMENT.md](TUI-DEVELOPMENT.md). The examples in this folder stay standalone so they remain copy-pasteable and keep the helper names covered by `tests/Unit/InteractiveTui.Tests.ps1`. Both examples restore the original console colours in `finally` and clear a painted background on hosts that do not use the alternate screen buffer.

| Example | Runtime | File |
| --- | --- | --- |
| Windows PowerShell 5.1 compatible | Windows PowerShell 5.1 or later | `Examples/InteractiveTui/Show-PstInteractiveTui51.ps1` |
| PowerShell 7 niceties | PowerShell 7.2+ (`#Requires -Version 7.2`) | `Examples/InteractiveTui/Show-PstInteractiveTui72.ps1` |

## Run

From the repository root:

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force

# Windows PowerShell 5.1 compatible example
./Examples/InteractiveTui/Show-PstInteractiveTui51.ps1

# PowerShell 7.2+ example
pwsh -File ./Examples/InteractiveTui/Show-PstInteractiveTui72.ps1
```

Each script can also import the repo module itself if it is not already loaded. Use `-ModulePath` to point at a different manifest.

Automated hosts, redirected input/output, and CI sessions skip the interactive UI and print a short message. `-SkipInteractive` does the same on purpose.

Dot-source a script to load its helper functions without starting the UI (used by Pester):

```powershell
. ./Examples/InteractiveTui/Show-PstInteractiveTui51.ps1
. ./Examples/InteractiveTui/Show-PstInteractiveTui72.ps1
```

## What the TUI does

Both examples:

1. Discover public functions with the module helper `Get-PstPublicFunction`, including its `$excludedFunctions` rules (`Open-PstTuiFunctionSelector`, `Show-PstTuiShowcase`, `Get-PstAutomationMode`, `Set-PstAutomationMode`, `New-PstModuleManifest`, and the GUI alias).
2. Group commands by verb and show each function's synopsis and full help.
3. Build a parameter editor from `(Get-Command).Parameters`, skipping common parameters. Prompt text, ValidateSet values, and `PassSwitch` behaviour reuse `Get-PstTuiParameterMap` when that map has an entry.
4. Let you tick switch parameters, pick ValidateSet values from a radio list, and type string values in an input field.
5. Preview the command line.
6. Run with `-WhatIf` first when the command supports ShouldProcess (`WhatIf` is present on `Get-Command`).
7. Run for real only after a Yes/No confirmation.

`New-PstFunction`, `New-PstScript`, `New-PstTuiScript`, and `New-PstModule` write files. Prefer `-WhatIf` and a throwaway path.

## Key bindings

| Key | Action |
| --- | --- |
| Up / Down | Move the selection |
| Tab | Move to the next item |
| Enter | Open, accept, or edit |
| Esc | Back, cancel, or quit from the main menu |
| Space | Tick a checkbox, or confirm a radio choice |
| Left / Right | Choose Yes/No on the confirmation screen |
| Backspace | Delete in the input field |
| Q | Quit from the main menu |
| Ctrl+C | Leave the TUI; console state is restored in `finally` |

The status bar at the bottom always shows the keys that apply to the current screen.

Widgets used in the flow:

- Navigable menu with a verb sub-menu
- Checkbox multi-select for switch parameters
- Radio / single-select for ValidateSet values and confirmation
- Progress bar and spinner while discovering functions, loading help, and running commands
- Status bar with key hints
- Input field for free-text parameters

## Windows PowerShell 5.1 example

The 5.1 script stays on syntax and APIs that Windows PowerShell 5.1 supports:

- `[Console]::ReadKey($true)` for arrows, Enter, Esc, Space, and Tab
- `[Console]::ForegroundColor` / `BackgroundColor`
- `[Console]::SetCursorPosition`
- Cursor hide/restore
- Box-drawing characters (`┌─┐│└┘`) when the console encoding can round-trip them; otherwise ASCII `+-|`

It does **not** use PowerShell 7-only syntax: no `??`, `?.`, ternary `? :`, `$PSStyle`, or `-Parallel`.

Classic spinner frames are `| / - \`. The progress bar is ASCII, for example `[#####---------------]  25%`.

## PowerShell 7.2+ example

The 7.2 script adds modern terminal features when the host supports them:

- `$PSStyle` and ANSI VT sequences
- 24-bit colour when `COLORTERM`, Windows Terminal, VS Code, or a similar host indicates truecolor
- Alternate screen buffer (`CSI ? 1049 h` / `l`)
- Unicode circle spinner `◐◓◑◒` and braille spinner `⠋⠙⠹…`
- Smooth block progress bar using `█▉▊▋▌▍▎▏` and `░`
- Highlighted selection bar
- Terminal resize detection (the next paint uses the new width and height)

Fallback:

- If `$Host.UI.SupportsVirtualTerminal` is false, the script uses classic `[Console]` colours, ASCII boxes, and the ASCII progress bar.
- If input or output is redirected, or the session is non-interactive, the UI does not start.

## Terminal compatibility

| Host | 5.1 example | 7.2 example |
| --- | --- | --- |
| Windows Terminal | Yes. Unicode boxes usually work. | Yes. VT, alternate buffer, and truecolor typically work. |
| Windows conhost | Yes. Older code pages fall back to ASCII boxes. | Yes on Windows PowerShell 7. VT depends on the Windows version and conhost settings. |
| VS Code integrated terminal | Yes, when the session is interactive. | Yes. Truecolor is usually available. |
| macOS Terminal / iTerm2 | Windows PowerShell 5.1 is not available. Use the 7.2 example. | Yes. |
| Linux terminals (GNOME Terminal, xterm, and similar) | Windows PowerShell 5.1 is not available. Use the 7.2 example. | Yes, when `pwsh` has an interactive TTY. |

`[Console]::ReadKey` needs a real console. Pipes, redirected stdin, GitHub Actions, and other CI hosts skip the UI.

## Console restore

Both scripts save colours, cursor visibility, Ctrl+C handling, and `[Console]::OutputEncoding`, then restore them in `finally`, including after errors and Ctrl+C. On start they switch output to UTF-8 when the host allows it. The 7.2 script also leaves the alternate screen buffer and shows the cursor again. If UTF-8 is unavailable, the 7.2 example falls back to ASCII progress blocks and Circle/Braille frames so `?` is not drawn.

## Tests

`tests/Unit/InteractiveTui.Tests.ps1`:

- Parses both scripts
- Checks the 5.1 script AST for PowerShell 7-only syntax
- Unit-tests pure helpers (menu index, checkbox toggle, radio clamp, progress bar strings, command-line preview, verb grouping)
- Confirms catalog discovery still goes through `Get-PstPublicFunction`
- Skips anything that needs a live interactive console
