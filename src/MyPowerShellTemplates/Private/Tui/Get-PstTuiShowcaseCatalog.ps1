function Get-PstTuiShowcaseCatalog {
    <#
    .SYNOPSIS
        Returns the showcase demo catalog used by Show-PstTuiShowcase.
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject[]])]
    param ()

    $demos = @(
        [PSCustomObject]@{
            Name        = 'Menu'
            Description = 'Navigable menu with wrap-around selection'
            Widget      = 'Menu'
        }
        [PSCustomObject]@{
            Name        = 'SubMenu'
            Description = 'Menu that opens a nested sub-menu'
            Widget      = 'Menu'
        }
        [PSCustomObject]@{
            Name        = 'Checkbox'
            Description = 'Multi-select checkbox list'
            Widget      = 'Checkbox'
        }
        [PSCustomObject]@{
            Name        = 'Radio'
            Description = 'Single-select radio list'
            Widget      = 'Radio'
        }
        [PSCustomObject]@{
            Name        = 'Progress'
            Description = 'Classic block and modern smooth progress bars'
            Widget      = 'Progress'
        }
        [PSCustomObject]@{
            Name        = 'Spinner'
            Description = 'In-place spinner styles that animate on one line'
            Widget      = 'Spinner'
        }
        [PSCustomObject]@{
            Name        = 'Table'
            Description = 'Simple table/grid with box drawing'
            Widget      = 'Table'
        }
        [PSCustomObject]@{
            Name        = 'Input'
            Description = 'Text input with validation'
            Widget      = 'Input'
        }
        [PSCustomObject]@{
            Name        = 'Confirm'
            Description = 'Yes/No confirmation dialog'
            Widget      = 'Confirm'
        }
        [PSCustomObject]@{
            Name        = 'Message'
            Description = 'Message dialog'
            Widget      = 'Message'
        }
        [PSCustomObject]@{
            Name        = 'StatusBar'
            Description = 'Status bar with key hints'
            Widget      = 'StatusBar'
        }
        [PSCustomObject]@{
            Name        = 'Theme'
            Description = 'Live Terminal/Classic/Modern theme preview with colour swatches'
            Widget      = 'Theme'
        }
    )

    return $demos
}

function Get-PstTuiShowcaseSnippet {
    <#
    .SYNOPSIS
        Returns a minimal copy-pasteable snippet for a showcase demo.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Classic', 'Modern')]
        [string]$Style = 'Classic'
    )

    $progressStyle = $Style
    $spinnerStyle = 'Classic'
    if ($Style -eq 'Modern') {
        $spinnerStyle = 'Circle'
    }

    switch ($Name) {
        'Menu' {
            return @"
`$index = 0
`$items = @('Build', 'Test', 'Quit')
# Up/Down: `$index = (`$index + `$delta + `$items.Count) % `$items.Count
# Draw: if (`$i -eq `$index) { '> ' } else { '  ' } + `$items[`$i]
"@
        }
        'SubMenu' {
            return @"
`$main = @('Tools', 'Quit')
`$tools = @('Format', 'Analyze', 'Back')
# Enter on Tools opens `$tools; Esc returns to `$main
"@
        }
        'Checkbox' {
            return @"
`$checked = @(`$false, `$true, `$false)
# Space toggles `$checked[`$index] = -not `$checked[`$index]
# Draw: if (`$checked[`$i]) { '[x]' } else { '[ ]' }
"@
        }
        'Radio' {
            return @"
`$choice = 0
`$options = @('Basic', 'Standard', 'Advanced')
# Draw: if (`$i -eq `$choice) { '(*)' } else { '( )' }
"@
        }
        'Progress' {
            if ($progressStyle -eq 'Modern') {
                return @"
`$percent = 50
`$width = 20
# Modern: eighth-blocks and light shade, for example 50% of width 8
# `$PSStyle is optional; fall back when VT is unavailable
"@
            }
            return @"
`$percent = 50
`$width = 10
`$filled = [int][Math]::Floor((`$percent / 100.0) * `$width)
`$bar = ('#' * `$filled) + ('-' * (`$width - `$filled))
'[{0}] {1,3}%' -f `$bar, `$percent
# Result: [#####-----]  50%
"@
        }
        'Spinner' {
            if ($spinnerStyle -eq 'Circle') {
                return @"
`$frames = @([char]0x25D0, [char]0x25D3, [char]0x25D1, [char]0x25D2)
`$braille = @([char]0x280B, [char]0x2819, [char]0x2839, [char]0x2838)
for (`$tick = 0; `$tick -lt 20; `$tick++) {
    `$glyph = `$frames[`$tick % `$frames.Count]
    Write-Host ("`r{0}  Working..." -f `$glyph) -NoNewline
    Start-Sleep -Milliseconds 80
}
Write-Host ("`r{0}  Working..." -f [char]0x2713)
"@
            }
            return @"
`$frames = @('|', '/', '-', '\')
for (`$tick = 0; `$tick -lt 20; `$tick++) {
    `$glyph = `$frames[`$tick % `$frames.Count]
    Write-Host ("`r{0}  Working..." -f `$glyph) -NoNewline
    Start-Sleep -Milliseconds 80
}
Write-Host "`r[OK]  Working..."
"@
        }
        'Table' {
            return @"
`$box = @{ Horizontal = '-'; Vertical = '|'; TopLeft = '+'; TopRight = '+'; BottomLeft = '+'; BottomRight = '+' }
# Header row, rule, then data rows padded to column widths
"@
        }
        'Input' {
            return @"
`$value = ''
# Append printable keys, Backspace deletes, Enter validates:
if ([string]::IsNullOrWhiteSpace(`$value)) { throw 'A value is required.' }
"@
        }
        'Confirm' {
            return @"
`$choice = 1  # 0 = Yes, 1 = No
# Left/Right toggles; Enter accepts `$choice -eq 0
"@
        }
        'Message' {
            return @"
Write-Host 'Operation complete.'
# Wait for a key, then restore the previous screen
"@
        }
        'StatusBar' {
            return @"
`$hint = 'Up/Down Move  Enter Select  Esc Back'
# Draw `$hint on the last console row
"@
        }
        'Theme' {
            if ($Style -eq 'Modern') {
                return @"
# Create a Modern theme in another module (PowerShell 7 + VT):
`$theme = @{
    TextAnsi   = `$PSStyle.Foreground.Cyan
    AccentAnsi = `$PSStyle.Foreground.Yellow
    ResetAnsi  = `$PSStyle.Reset
}
[Console]::Write("`$([char]27)[2;3H`$(`$theme.TextAnsi)Ready`$(`$theme.ResetAnsi)")
# Fall back to ConsoleColor when SupportsVirtualTerminal is `$false
"@
            }
            return @"
# Create a Classic theme in another module:
`$theme = @{
    TextForeground   = [ConsoleColor]::White
    AccentForeground = [ConsoleColor]::Yellow
    Background       = [ConsoleColor]::DarkBlue
}
[Console]::ForegroundColor = `$theme.AccentForeground
[Console]::BackgroundColor = `$theme.Background
Write-Host 'Ready'
# Always restore colours in finally
"@
        }
        default {
            return '# No snippet for this demo.'
        }
    }
}
