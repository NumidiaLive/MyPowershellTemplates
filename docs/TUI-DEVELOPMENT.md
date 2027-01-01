# Build your own TUI

This guide shows how to explore the module TUI widgets, scaffold a self-contained script, customise it, and test it the same way the end-to-end Pester suite does.

Related reading:

- [INTERACTIVE-TUI.md](INTERACTIVE-TUI.md) — the standalone retro examples from PR #27
- [TUI-RENDERING.md](TUI-RENDERING.md) — fullscreen versus inline drawing, trade-offs, and benchmarks
- [TESTING-GUIDE.md](TESTING-GUIDE.md) — Pester and analyzer workflow

## Showcase

Import the module, list the demos, then open the gallery in a real console:

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force

Show-PstTuiShowcase -ListDemos
Show-PstTuiShowcase
Show-PstTuiShowcase -Style Terminal
Show-PstTuiShowcase -Style Classic
Show-PstTuiShowcase -Style Modern
Show-PstTuiShowcase -Demo Progress
Show-PstTuiShowcase -Demo Spinner -Ascii
Show-PstTuiShowcase -Mode Inline
Show-PstTuiShowcase -Mode Inline -Demo Menu
```

`-Style Auto` (the default) uses the **Terminal** theme. Terminal keeps the host's own background and only colours text, borders, and selection. Selected rows use reverse video (`ESC[7m`) when VT is available. On Windows PowerShell 5.1 the selection swaps the console's current foreground and background so the highlight stays readable on a dark or light host. **Classic** is the solid blue retro look. **Modern** is the PowerShell 7 `$PSStyle`/ANSI look and falls back to Terminal when virtual terminal support is missing.

Rendering composes each screen into an off-screen frame buffer, then writes only the lines that changed. Diffs compare cached line keys rather than every cell. A menu move redraws the previous and current selected rows only. The first draw, a screen switch, and a resize do a full paint. Spinner ticks update the glyph line. The showcase does not call `[Console]::Clear()` on every keypress. Non-animated screens block on `[Console]::ReadKey`. Animated screens read a queued key immediately and sleep only while idle. Repeated arrow keys are drained and coalesced into one redraw. On PowerShell 7 with VT, frames are wrapped in synchronized output (`ESC[?2026h` … `ESC[?2026l`) and the alternate screen buffer. Terminals that ignore synchronized output still receive the same line updates.

Leaving the showcase always restores console state in `finally`, including Ctrl+C and errors. VT hosts reset attributes (`ESC[0m`), end synchronized output, leave the alternate buffer, and show the cursor. Non-VT hosts restore the original colours and clear the painted area so a Classic blue background does not remain.

`-ListDemos` writes objects with `Name`, `Description`, and `Widget`. It works in CI and redirected sessions.

If the host is not interactive, `Show-PstTuiShowcase` prints a short message and returns. It does not throw.

Inside the gallery:

| Key | Action |
| --- | --- |
| Up / Down | Move the selection |
| Enter | Open the selected demo |
| C | View a minimal copy-pasteable snippet |
| Esc or Q | Leave the gallery |

Each demo is one widget: menu, sub-menu, checkbox, radio, progress, spinner, table, input, confirm, message, status bar, or theme.

The **Spinner** demo animates Classic, Circle, and Braille glyphs in place on one line until you press a key. It is an indeterminate busy indicator, not a progress bar. Progress stays in the Progress demo and shows a determinate percentage.

The **Theme** demo is a live preview. Use Left/Right or Tab to cycle Terminal, Classic, and Modern. Modern falls back to Terminal when virtual terminal support is missing. The preview shows colour swatches, a box border, selected and unselected rows, a sample progress bar, an in-place spinner, and a VT/truecolour capability line. Press `C` on Theme to copy a snippet that creates and uses a theme in another module.

## Generate a script

`New-PstTuiScript` writes a script that does **not** import MyPowerShellTemplates at runtime.

```powershell
New-PstTuiScript -Name BuildMenu -Template Basic -PSVersion 5.1 -Path ./scratch
New-PstTuiScript -Name DeployUi -Template Interactive -PSVersion 7 -Path ./scratch
New-PstTuiScript -Name BuildMenu -Force
New-PstTuiScript -Name BuildMenu -WhatIf
```

| Parameter | Values | Meaning |
| --- | --- | --- |
| `-Name` | identifier | File name without `.ps1` |
| `-Path` | directory | Destination folder. Defaults to the current location |
| `-Template` | `Basic`, `Interactive`, `Inline` | Basic is menu + progress. Interactive adds checkbox toggles, spinner, input check, and console restore. Inline stays in the current scrollback |
| `-PSVersion` | `5.1`, `7` | 5.1 uses `#Requires -Version 5.1`, `ReadKey`, and `ConsoleColor`. 7 uses `#Requires -Version 7.2`, `$PSStyle`/ANSI, and the alternate screen buffer |
| `-Force` | switch | Overwrite an existing file |
| `-WhatIf` | switch | Show the target path and write nothing |

To scaffold a function instead of a script:

```powershell
New-PstFunction -Verb Show -Noun BuildMenu -Template Tui -PSVersion 5.1
New-PstFunction -Verb Show -Noun DeployUi -Template InteractiveTui -PSVersion 7
New-PstTuiScript -Name DeployInline -Template Inline -PSVersion 5.1 -Path ./scratch
New-PstFunction -Verb Show -Noun DeployInline -Template InlineTui -PSVersion 7
```

`Open-PstTuiFunctionSelector` lists `New-PstTuiScript` and prompts for `Name`, `Path`, `Template`, and `PSVersion`.

## Customise the generated script

1. Dot-source the file to load helpers without starting the UI: `. ./scratch/BuildMenu.ps1`
2. Change the `$items` menu labels in the main loop.
3. Keep helper functions pure where you can: menu index, progress bar string, spinner frame, checkbox toggle.
4. Leave console restore in `finally`. Restore original colours first, then clear on 5.1 so a painted background does not stay on screen.
5. Keep the `#Requires` line that matches the runtime you generated.

The generated helpers are named from the script name. For `BuildMenu.ps1` you get `Move-BuildMenuMenuIndex`, `Format-BuildMenuProgressBar`, and `Get-BuildMenuSpinnerFrame`.

## Test it like the E2E suite

The file `tests/Unit/New-PstTuiScript.E2E.Tests.ps1` is written as a how-to. For each template and PowerShell version it:

1. Runs `New-PstTuiScript` into `$TestDrive`
2. Asserts the file exists
3. Parses the file and expects zero errors
4. Checks the 5.1 variant for PowerShell 7-only syntax
5. Runs PSScriptAnalyzer with `PSScriptAnalyzerSettings.psd1` and expects zero errors or warnings
6. Dot-sources the script and calls the menu and progress helpers
7. Confirms `-WhatIf` writes nothing
8. Confirms `-Force` is required to overwrite

Run it with:

```powershell
Invoke-Pester -Path ./tests/Unit/New-PstTuiScript.E2E.Tests.ps1
Invoke-Pester -Path ./tests/Unit/TuiHelpers.Tests.ps1
Invoke-Pester -Path ./tests/Unit/Show-PstTuiShowcase.Tests.ps1
```

Interactive widget loops are skipped when the host is not a real console.

## PowerShell 5.1 and 7 differences

| Topic | 5.1 | 7 |
| --- | --- | --- |
| `#Requires` | 5.1 | 7.2 |
| Colour | `[Console]::ForegroundColor` / `ConsoleColor` | `$PSStyle` and ANSI when VT works |
| Progress | `[#####-----]  50%` | Block glyphs, with ASCII fallback |
| Spinner | `\| / - \` rewritten in place with `` `r ``. Circle and Braille use Unicode when UTF-8 works, otherwise `. o O o` and `[=  ]` | Circle `◐◓◑◒` and braille, rewritten in place |
| Screen | Clear and redraw | Alternate screen buffer when VT works |
| Syntax in shared module code | No `??`, `?.`, or ternary | Those features stay behind runtime checks |

Shared module helpers in `Private/Tui/` stay on PowerShell 5.1 syntax. PowerShell 7 niceties are gated with `$PSVersionTable.PSVersion.Major -ge 7`.

## Terminal compatibility

`[Console]::ReadKey` needs a real console. A session stays interactive when that console is attached and stdin/stdout are not redirected, including VS Code, Cursor, Windows Terminal, conhost, and `-NoExit -Command` launches. Pipes, redirected stdin or stdout, `CI` / `GITHUB_ACTIONS` / `TF_BUILD`, `-NonInteractive`, and non-console hosts skip the UI. `-Command` alone does not skip the UI.

| Host | Classic | Modern |
| --- | --- | --- |
| Windows Terminal | Yes | Yes, VT and truecolour usually work |
| Windows conhost | Yes. Older code pages fall back to ASCII boxes | VT depends on the Windows version |
| VS Code integrated terminal | Yes, when interactive | Yes |
| macOS / Linux terminals | Use PowerShell 7 | Yes, when `pwsh` has a TTY |

If `$Host.UI.SupportsVirtualTerminal` is false, or output is redirected, Modern falls back to Classic colours and ASCII-friendly drawing.

Windows PowerShell 5.1 often starts with an OEM code page, so Unicode spinner glyphs become `?`. The showcase saves `[Console]::OutputEncoding` and `$OutputEncoding`, switches to UTF-8 without BOM when the host allows it, and restores the original encoding in `finally`. Unicode is treated as available only when the output encoding is UTF-8 / code page 65001 and the glyphs round-trip. Fonts cannot be detected reliably. If a host still cannot draw Circle or Braille, pass `-Ascii` to force ASCII frames (`. o O o` and a `[=  ]` bounce). The Spinner demo labels those rows `Circle (ASCII fallback)` and `Braille (ASCII fallback)`. The same encoding switch, restore, and ASCII fallback apply to generated TUI scripts and the InteractiveTui examples.

## Reusable rendering layer

Private helpers live under `src/MyPowerShellTemplates/Private/Tui/`:

- Pure functions return strings or state and are unit-tested
- Console functions call `ReadKey` / `SetCursorPosition` and restore state in `finally`

The PR #27 examples in `Examples/InteractiveTui/` stay standalone. They remain copy-pasteable samples, keep their own helper names, and do not take a runtime dependency on the module TUI layer. `Show-PstTuiShowcase` uses the module layer.
