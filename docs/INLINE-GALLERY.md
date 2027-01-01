# Inline gallery

`Show-PstTuiShowcase -Mode Inline` draws each demo in the current scrollback. Lines rewrite in place, use the terminal's default colours, and collapse to a short summary when the demo finishes. `-Ascii` forces the Windows PowerShell 5.1 glyph set.

```powershell
Show-PstTuiShowcase -Mode Inline -ListDemos
Show-PstTuiShowcase -Mode Inline
Show-PstTuiShowcase -Mode Inline -Demo Spinner
Show-PstTuiShowcase -Mode Inline -Demo Progress -Ascii
```

A redirected or CI session can still list demos. `-Demo Spinner`, `-Demo Progress`, and `-Demo TaskList` print a finished snapshot. Other demos say they need an interactive console. The gallery loop itself needs a real console.

Examples that open this gallery:

```powershell
./Examples/InlineTui/Show-PstInlineTui72.ps1
./Examples/InlineTui/Show-PstInlineTui51.ps1
./Examples/InlineTui/Show-PstInlineTui72.ps1 -Demo LogTail
```

## Spinner

Fourteen styles animate together, each on its own line: Classic, Circle, Braille, Dots, Line, Arc, Bounce, Pulse, Clock, Moon, Arrows, Star, Toggle, and Box. Every style has an ASCII fallback.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Spinner
Write-PstInlineSpinner -Label 'Restoring packages'
```

## Progress

Shows a classic block bar, a smooth bar, a shaded gradient bar, a percent-only line, a bar with ETA and rate, an indeterminate bouncing bar, and two stacked bars that advance together.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Progress
0..10 | ForEach-Object { Write-PstInlineProgress -Percent ($_ * 10) -Label 'Copying' }
```

## TaskList

Installer-style steps move from a spinner to a done or failed mark, then leave a summary.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo TaskList
```

## Menu

Arrow-key selection. The block rewrites in place and collapses to the chosen item.

```powershell
Read-PstInlineMenu -Item @('Build', 'Test', 'Quit') -Title 'Actions'
Read-PstUiMenu -Item @('Build', 'Test', 'Quit') -DisplayMode Inline
```

## Radio

Single-select list. The current row shows `(*)`.

```powershell
Read-PstInlineRadio -Item @('Stable', 'Preview', 'Nightly') -Title 'Channel'
Read-PstUiRadio -Item @('Stable', 'Preview') -DisplayMode Inline
```

## Checkbox

Multi-select list. Space toggles the current row.

```powershell
Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false)
```

## Input

Text entry with validation. The demo accepts a name that starts with a letter.

```powershell
Read-PstInlineInput -Prompt 'Module name' -Default 'MyModule' -Validate { param($text) $text -match '^[A-Za-z][A-Za-z0-9]+$' }
Read-PstUiInput -Prompt 'Module name' -Default 'MyModule' -DisplayMode Inline
```

## Confirm

Yes/No prompt. Left and Right move the choice. Y and N answer directly.

```powershell
Read-PstInlineConfirm -Prompt 'Continue?'
```

## Navigation

A parent menu opens a nested Tools menu. Back and Esc return to the parent.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Navigation
```

## Table

A boxed table in the scrollback. Press a key to collapse it to a row count.

```powershell
$rows = @([PSCustomObject]@{ Name = 'Accounts'; Amount = 3 })
Show-PstInlineTable -InputObject $rows -Property Name, Amount
Show-PstUiTable -InputObject $rows -Property Name, Amount -DisplayMode Inline
```

`Show-PstUiTable -DisplayMode Inline` keeps the plain consumer table. `Show-PstInlineTable` is the boxed inline view used by the gallery.

## Panel

A key/value block for a few details.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Panel
```

## Message

Info, warning, and error boxes.

```powershell
Show-PstInlineMessage -Message 'Settings saved.' -Kind Info
Show-PstInlineMessage -Message 'Disk space is low.' -Kind Warn
Show-PstInlineMessage -Message 'Publish failed.' -Kind Error
Show-PstUiMessage -Message 'Settings saved.' -DisplayMode Inline
```

## StatusBar

One status line rewrites in place, then collapses to `Status: ready`.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo StatusBar
```

## Countdown

A single line counts down and then reports that the countdown finished.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Countdown
```

## LogTail

New log lines arrive while only the last four stay on screen.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo LogTail
```

## Typewriter

Text appears one character at a time on one line.

```powershell
Show-PstTuiShowcase -Mode Inline -Demo Typewriter
```

See [TUI-RENDERING.md](TUI-RENDERING.md) for the redraw rules and [COMMAND-REFERENCE.md](COMMAND-REFERENCE.md) for parameters.
