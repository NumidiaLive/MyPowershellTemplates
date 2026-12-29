# Off-screen frame buffer and dirty-region diff. No console I/O in the pure helpers.

$script:PstTuiActiveFrame = $null
$script:PstTuiPreviousFrame = $null
$script:PstTuiFrameWriteLog = $null

function New-PstTuiFrame {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Creates an in-memory frame buffer and does not change system state.')]
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Width,

        [Parameter(Mandatory = $true)]
        [int]$Height,

        [Parameter(Mandatory = $false)]
        [hashtable]$Theme
    )

    if ($Width -lt 1) { $Width = 1 }
    if ($Height -lt 1) { $Height = 1 }

    $fillFg = [ConsoleColor]::Gray
    $fillBg = $null
    $preserve = $true
    if ($Theme) {
        if ($Theme.ContainsKey('TextForeground')) { $fillFg = $Theme.TextForeground }
        if ($Theme.ContainsKey('PreserveBackground') -and $Theme.PreserveBackground) {
            $preserve = $true
            $fillBg = $null
        }
        elseif ($Theme.ContainsKey('Background')) {
            $preserve = $false
            $fillBg = $Theme.Background
        }
    }

    $rows = New-Object 'object[]' $Height
    for ($y = 0; $y -lt $Height; $y++) {
        $cells = New-Object 'object[]' $Width
        for ($x = 0; $x -lt $Width; $x++) {
            $cells[$x] = @{
                Char = ' '
                Fg   = $fillFg
                Bg   = $fillBg
                Ansi = ''
            }
        }
        $rows[$y] = $cells
    }

    return @{
        Width               = $Width
        Height              = $Height
        Rows                = $rows
        Theme               = $Theme
        PreserveBackground  = $preserve
    }
}

function Set-PstTuiFrameText {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Updates an in-memory frame buffer and does not change system state.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame,

        [Parameter(Mandatory = $true)]
        [int]$Left,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$ForegroundColor = [ConsoleColor]::Gray,

        [Parameter(Mandatory = $false)]
        [AllowNull()]
        $BackgroundColor = $null,

        [Parameter(Mandatory = $false)]
        [string]$AnsiPrefix = ''
    )

    if ($null -eq $Text) { $Text = '' }
    if ($Top -lt 0 -or $Top -ge $Frame.Height) { return }
    if ($Left -lt 0) {
        if ($Text.Length -le (-$Left)) { return }
        $Text = $Text.Substring(-$Left)
        $Left = 0
    }
    if ($Left -ge $Frame.Width) { return }

    $max = $Frame.Width - $Left
    if ($Text.Length -gt $max) {
        $Text = $Text.Substring(0, $max)
    }

    $bg = $BackgroundColor
    if ($Frame.PreserveBackground) {
        $bg = $null
    }

    $row = $Frame.Rows[$Top]
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $row[$Left + $i] = @{
            Char = [string]$Text[$i]
            Fg   = $ForegroundColor
            Bg   = $bg
            Ansi = $AnsiPrefix
        }
    }
}

function Get-PstTuiFrameLine {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame,

        [Parameter(Mandatory = $true)]
        [int]$Top
    )

    if ($Top -lt 0 -or $Top -ge $Frame.Height) {
        return ''
    }
    $chars = New-Object System.Text.StringBuilder
    foreach ($cell in @($Frame.Rows[$Top])) {
        [void]$chars.Append([string]$cell.Char)
    }
    return $chars.ToString()
}

function Get-PstTuiFrameText {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame
    )

    $lines = New-Object System.Collections.ArrayList
    for ($y = 0; $y -lt $Frame.Height; $y++) {
        [void]$lines.Add((Get-PstTuiFrameLine -Frame $Frame -Top $y).TrimEnd())
    }
    return ($lines -join "`n")
}

function Test-PstTuiFrameCellEqual {
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        $LeftCell,

        [Parameter(Mandatory = $true)]
        $RightCell
    )

    if ([string]$LeftCell.Char -ne [string]$RightCell.Char) { return $false }
    if ([string]$LeftCell.Fg -ne [string]$RightCell.Fg) { return $false }
    if ([string]$LeftCell.Bg -ne [string]$RightCell.Bg) { return $false }
    if ([string]$LeftCell.Ansi -ne [string]$RightCell.Ansi) { return $false }
    return $true
}

function Compare-PstTuiFrame {
    <#
    .SYNOPSIS
        Returns dirty cell runs between two frames. An unchanged pair returns an empty list.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $false)]
        [hashtable]$Previous,

        [Parameter(Mandatory = $true)]
        [hashtable]$Current
    )

    $full = $false
    if ($null -eq $Previous) {
        $full = $true
    }
    elseif ($Previous.Width -ne $Current.Width -or $Previous.Height -ne $Current.Height) {
        $full = $true
    }

    $runs = New-Object System.Collections.ArrayList
    for ($y = 0; $y -lt $Current.Height; $y++) {
        $x = 0
        while ($x -lt $Current.Width) {
            $changed = $full
            if (-not $changed) {
                $changed = -not (Test-PstTuiFrameCellEqual -LeftCell $Previous.Rows[$y][$x] -RightCell $Current.Rows[$y][$x])
            }
            if (-not $changed) {
                $x++
                continue
            }

            $start = $x
            $text = New-Object System.Text.StringBuilder
            $first = $Current.Rows[$y][$x]
            while ($x -lt $Current.Width) {
                $cell = $Current.Rows[$y][$x]
                $still = $full
                if (-not $still) {
                    $still = -not (Test-PstTuiFrameCellEqual -LeftCell $Previous.Rows[$y][$x] -RightCell $cell)
                }
                if (-not $still) { break }
                if ([string]$cell.Fg -ne [string]$first.Fg -or [string]$cell.Bg -ne [string]$first.Bg -or [string]$cell.Ansi -ne [string]$first.Ansi) {
                    break
                }
                [void]$text.Append([string]$cell.Char)
                $x++
            }

            [void]$runs.Add([PSCustomObject]@{
                    Left  = $start
                    Top   = $y
                    Text  = $text.ToString()
                    Fg    = $first.Fg
                    Bg    = $first.Bg
                    Ansi  = $first.Ansi
                })
        }
    }

    return @($runs)
}

function Start-PstTuiFrame {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Opens an in-memory frame buffer and does not change system state.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $size = Get-PstTuiWindowSize
    $width = $size.Width - 1
    if ($width -lt 20) { $width = $size.Width }
    $script:PstTuiActiveFrame = New-PstTuiFrame -Width $width -Height $size.Height -Theme $Theme
}

function Complete-PstTuiFrame {
    [CmdletBinding()]
    [OutputType([object[]])]
    param ()

    if ($null -eq $script:PstTuiActiveFrame) {
        return @()
    }

    $current = $script:PstTuiActiveFrame
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 1
    if ($width -lt 20) { $width = $size.Width }
    if ($null -ne $script:PstTuiPreviousFrame) {
        if ($script:PstTuiPreviousFrame.Width -ne $width -or $script:PstTuiPreviousFrame.Height -ne $size.Height) {
            $script:PstTuiPreviousFrame = $null
        }
    }

    $runs = @(Compare-PstTuiFrame -Previous $script:PstTuiPreviousFrame -Current $current)
    Write-PstTuiFrameRun -Run $runs -Theme $current.Theme -FullRedraw:($null -eq $script:PstTuiPreviousFrame)
    $script:PstTuiPreviousFrame = $current
    $script:PstTuiActiveFrame = $null
    return $runs
}

function Reset-PstTuiFrameHistory {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Clears in-memory frame history and does not change system state.')]
    [CmdletBinding()]
    param ()

    $script:PstTuiActiveFrame = $null
    $script:PstTuiPreviousFrame = $null
}
