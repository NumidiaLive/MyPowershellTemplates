# Fullscreen and inline TUI rendering

This page explains how the module draws a TUI, why arrow keys felt slow, what changed, and when to use fullscreen versus inline mode.

Related reading:

- [TUI-DEVELOPMENT.md](TUI-DEVELOPMENT.md) — showcase, generators, and tests
- [COMMAND-REFERENCE.md](COMMAND-REFERENCE.md) — public parameters
- [INTERACTIVE-TUI.md](INTERACTIVE-TUI.md) — standalone retro examples

## Two ways to draw

**Fullscreen** (`Show-PstTuiShowcase`, generated Basic/Interactive scripts) takes over the window. It paints a box, a status bar, and the widget, then restores the previous screen on exit.

**Inline** (`Show-PstTuiShowcase -Mode Inline`, `Read-PstInlineMenu`, generated Inline scripts) stays in the current scrollback. It prints only the lines a widget needs, uses the terminal's default colours, and collapses those lines to a short summary when the widget finishes. A later key moves the cursor up by the previous block height, clears those rows, and redraws them. The height counts wrapped rows, so a block that starts near the bottom of the buffer still rewrites in place after the console scrolls.

Notable CLI tools already work this way: a spinner or progress bar rewrites one line, and a selection menu prints the list in the user's own colour scheme.

## What made fullscreen feel slow

The earlier flicker fix stopped clearing the whole screen on every key. Measurement on this repository still showed that a keypress was expensive **before any console write**:

| Step on the old fullscreen path | Average cost |
| --- | --- |
| Create a 79x24 frame by filling every cell in a PowerShell loop | 18.8 ms |
| Copy that frame cell by cell on every menu move | 25.3 ms |
| Rebuild chrome, box, and menu for one paint | 40.8 ms |
| Menu move fast-path (copy + two rows + diff) | 27.5 ms |
| Format the menu strings only | 1.4 ms |

The owner's hypothesis was right about drawing cost, with one extra cause: the fullscreen path was also **computing** a whole screen in PowerShell on every arrow key. `Update-PstTuiMenuSelectionRow` copied the previous 79x24 frame just to change two rows. Spinner, progress, confirm, and theme ticks allocated a new frame and redrew the box even when only one line changed.

Console writes still matter. A VT host can flush a frame in one buffered `[Console]::Write`. The non-VT path used to issue a cursor move and colour change per run. That path is now coalesced, and virtual terminal output is used whenever the host reports support, including Windows PowerShell 5.1.

These were **not** the main key-response costs:

- `[Console]::ReadKey` on menus already blocked until a key arrived
- Idle sleeps run only on animated spinner/progress/theme screens
- Dirty-row diffs were already cheap (about 1 ms)

## What changed in fullscreen

- Frame rows are cloned from a cached blank template instead of filled cell by cell
- Menu moves update the last painted frame in place and flush only the old and new rows
- Spinner, progress, confirm, input, and theme ticks rewrite the lines that changed
- VT hosts, including PowerShell 5.1 when the console supports it, flush one buffered payload
- Flicker-free dirty rows, exit cleanup, UTF-8/ASCII fallback, and PS 5.1 compatibility stay in place

Fullscreen is still the right tool when you want a dedicated screen, a status bar, and a theme.

## Measured differences after the change

`Measure-PstTuiRender` times the in-memory paths with a fake console writer, so the numbers isolate compose and key-response cost:

```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 -Force
Measure-PstTuiRender
```

Typical PowerShell 7 results on this Linux host after the change:

| Measurement | Mode | Average |
| --- | --- | --- |
| Frame create 79x24 | Fullscreen | 1.4 ms |
| Chrome and menu compose | Fullscreen | 17.0 ms |
| Menu key response (two moves) | Fullscreen | 4.7 ms |
| Menu format | Inline | 1.1 ms |
| Checkbox format | Inline | 0.9 ms |
| Progress format | Inline | 0.2 ms |

A fullscreen arrow key is now about 2-3 ms of compose work instead of about 27 ms. Inline stays cheaper because it never builds a 79x24 cell buffer. First paint and screen switches in fullscreen still compose the chrome; later keys do not.

Re-run the benchmark on the machine you care about. Absolute times vary by host. The self-hosted CI runner skips timing assertions when `PST_SKIP_PERF_TESTS=true`.

## When to use which

| Need | Use |
| --- | --- |
| Dedicated app screen, status bar, theme preview | Fullscreen showcase or Basic/Interactive templates |
| Progress during a script, a picker in a pipeline-style session, CI-friendly fallback | Inline mode and the `*-PstInline*` commands |
| Keep the user's colour scheme and scrollback | Inline |
| Teach both styles | `Show-PstTuiShowcase` and `Show-PstTuiShowcase -Mode Inline` |

Every inline demo, with a short snippet, is listed in [INLINE-GALLERY.md](INLINE-GALLERY.md).

## Inline commands

```powershell
Show-PstTuiShowcase -Mode Inline -ListDemos
Show-PstTuiShowcase -Mode Inline
Show-PstTuiShowcase -Mode Inline -Demo Spinner

Read-PstInlineMenu -Item @('Build', 'Test', 'Quit') -Title 'Actions'
Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false)
Read-PstInlineConfirm -Prompt 'Continue?'
Write-PstInlineSpinner -Label 'Restoring packages'
0..10 | ForEach-Object { Write-PstInlineProgress -Percent ($_ * 10) -Label 'Copying' }
```

Non-interactive hosts do not call `ReadKey`. That means redirected stdin or stdout, CI, `-NonInteractive`, or a non-console host. A real console started with `-Command` stays interactive. Menus return the first item, checkboxes keep their defaults, confirm returns `$false` unless `-DefaultYes` is set, and spinner/progress print a finished line.

Generate a self-contained inline script or function:

```powershell
New-PstTuiScript -Name DeployInline -Template Inline -PSVersion 5.1
New-PstTuiScript -Name DeployInline -Template Inline -PSVersion 7
New-PstFunction -Verb Show -Noun DeployInline -Template InlineTui -PSVersion 5.1
Open-PstTuiFunctionSelector -Inline
```

Examples that import the module live in `Examples/InlineTui/`.

## Compatibility

Shared helpers stay on PowerShell 5.1 syntax. Inline mode does not enter the alternate buffer and does not paint a background. Fullscreen still restores colours, cursor, encoding, and the alternate buffer in `finally`.
