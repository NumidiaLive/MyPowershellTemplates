# Off-screen frame buffer and dirty-region diff. No console I/O in the pure helpers.
# Rows store parallel arrays and a cached line key so diffs compare whole lines.

$script:PstTuiActiveFrame = $null
$script:PstTuiPreviousFrame = $null
$script:PstTuiFrameWriteLog = $null
$script:PstTuiBlankLineCache = @{}

function Get-PstTuiBlankLine {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Width
    )

    if ($Width -lt 1) { $Width = 1 }
    $key = [string]$Width
    if ($script:PstTuiBlankLineCache.ContainsKey($key)) {
        return [string]$script:PstTuiBlankLineCache[$key]
    }
    $blank = ' ' * $Width
    $script:PstTuiBlankLineCache[$key] = $blank
    return $blank
}

function Update-PstTuiFrameRowCache {
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Updates an in-memory frame row cache and does not change system state.')]
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Row
    )

    $width = $Row.Chars.Length
    $text = New-Object System.Text.StringBuilder $width
    $key = New-Object System.Text.StringBuilder ($width * 4)
    for ($x = 0; $x -lt $width; $x++) {
        [void]$text.Append($Row.Chars[$x])
        [void]$key.Append($Row.Chars[$x])
        [void]$key.Append([char]31)
        [void]$key.Append([string]$Row.Fg[$x])
        [void]$key.Append([char]31)
        [void]$key.Append([string]$Row.Bg[$x])
        [void]$key.Append([char]31)
        [void]$key.Append([string]$Row.Ansi[$x])
        [void]$key.Append([char]30)
    }
    $Row.Text = $text.ToString()
    $Row.Key = $key.ToString()
}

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

    $blankText = Get-PstTuiBlankLine -Width $Width
    $rows = New-Object 'object[]' $Height
    for ($y = 0; $y -lt $Height; $y++) {
        $chars = New-Object 'char[]' $Width
        $fgs = New-Object 'object[]' $Width
        $bgs = New-Object 'object[]' $Width
        $ansis = New-Object 'string[]' $Width
        for ($x = 0; $x -lt $Width; $x++) {
            $chars[$x] = [char]' '
            $fgs[$x] = $fillFg
            $bgs[$x] = $fillBg
            $ansis[$x] = ''
        }
        $row = @{
            Chars = $chars
            Fg    = $fgs
            Bg    = $bgs
            Ansi  = $ansis
            Text  = $blankText
            Key   = ''
        }
        Update-PstTuiFrameRowCache -Row $row
        $rows[$y] = $row
    }

    return @{
        Width              = $Width
        Height             = $Height
        Rows               = $rows
        Theme              = $Theme
        PreserveBackground = $preserve
    }
}

function Copy-PstTuiFrame {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame
    )

    $copy = New-PstTuiFrame -Width $Frame.Width -Height $Frame.Height -Theme $Frame.Theme
    for ($y = 0; $y -lt $Frame.Height; $y++) {
        $src = $Frame.Rows[$y]
        $dst = $copy.Rows[$y]
        for ($x = 0; $x -lt $Frame.Width; $x++) {
            $dst.Chars[$x] = $src.Chars[$x]
            $dst.Fg[$x] = $src.Fg[$x]
            $dst.Bg[$x] = $src.Bg[$x]
            $dst.Ansi[$x] = $src.Ansi[$x]
        }
        $dst.Text = $src.Text
        $dst.Key = $src.Key
    }
    return $copy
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
        [string]$AnsiPrefix = '',

        [Parameter(Mandatory = $false)]
        [switch]$KeepBackground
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
    if ($Frame.PreserveBackground -and -not $KeepBackground) {
        $bg = $null
    }

    $row = $Frame.Rows[$Top]
    for ($i = 0; $i -lt $Text.Length; $i++) {
        $row.Chars[$Left + $i] = $Text[$i]
        $row.Fg[$Left + $i] = $ForegroundColor
        $row.Bg[$Left + $i] = $bg
        $row.Ansi[$Left + $i] = $AnsiPrefix
    }
    Update-PstTuiFrameRowCache -Row $row
}

function Get-PstTuiFrameCell {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame,

        [Parameter(Mandatory = $true)]
        [int]$Left,

        [Parameter(Mandatory = $true)]
        [int]$Top
    )

    if ($Top -lt 0 -or $Top -ge $Frame.Height -or $Left -lt 0 -or $Left -ge $Frame.Width) {
        return @{
            Char = ' '
            Fg   = [ConsoleColor]::Gray
            Bg   = $null
            Ansi = ''
        }
    }

    $row = $Frame.Rows[$Top]
    return @{
        Char = [string]$row.Chars[$Left]
        Fg   = $row.Fg[$Left]
        Bg   = $row.Bg[$Left]
        Ansi = [string]$row.Ansi[$Left]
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
    return [string]$Frame.Rows[$Top].Text
}

function Get-PstTuiFrameText {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Frame
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    for ($y = 0; $y -lt $Frame.Height; $y++) {
        [void]$lines.Add(([string]$Frame.Rows[$y].Text).TrimEnd())
    }
    return [string]::Join("`n", $lines.ToArray())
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

function Add-PstTuiFrameLineRun {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [System.Collections.ArrayList]$Run,

        [Parameter(Mandatory = $true)]
        [hashtable]$Row,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $true)]
        [int]$Width
    )

    $x = 0
    while ($x -lt $Width) {
        $start = $x
        $fg = $Row.Fg[$x]
        $bg = $Row.Bg[$x]
        $ansi = [string]$Row.Ansi[$x]
        $text = New-Object System.Text.StringBuilder
        while ($x -lt $Width) {
            if ([string]$Row.Fg[$x] -ne [string]$fg -or [string]$Row.Bg[$x] -ne [string]$bg -or [string]$Row.Ansi[$x] -ne $ansi) {
                break
            }
            [void]$text.Append($Row.Chars[$x])
            $x++
        }
        [void]$Run.Add([PSCustomObject]@{
                Left = $start
                Top  = $Top
                Text = $text.ToString()
                Fg   = $fg
                Bg   = $bg
                Ansi = $ansi
            })
    }
}

function Compare-PstTuiFrame {
    <#
    .SYNOPSIS
        Returns dirty line runs between two frames. An unchanged pair returns an empty list.
        Comparison is line-based: a row is rewritten only when its cached line key changes.
    #>
    [CmdletBinding()]
    [OutputType([object[]])]
    param (
        [Parameter(Mandatory = $false)]
        [hashtable]$Previous,

        [Parameter(Mandatory = $true)]
        [hashtable]$Current,

        [Parameter(Mandatory = $false)]
        [int[]]$Row
    )

    $full = $false
    if ($null -eq $Previous) {
        $full = $true
    }
    elseif ($Previous.Width -ne $Current.Width -or $Previous.Height -ne $Current.Height) {
        $full = $true
    }

    $runs = New-Object System.Collections.ArrayList
    if ($Row -and $Row.Count -gt 0 -and -not $full) {
        for ($i = 0; $i -lt $Row.Count; $i++) {
            $y = [int]$Row[$i]
            if ($y -lt 0 -or $y -ge $Current.Height) { continue }
            if ([string]$Previous.Rows[$y].Key -eq [string]$Current.Rows[$y].Key) { continue }
            Add-PstTuiFrameLineRun -Run $runs -Row $Current.Rows[$y] -Top $y -Width $Current.Width
        }
        return @($runs)
    }

    for ($y = 0; $y -lt $Current.Height; $y++) {
        if (-not $full) {
            if ([string]$Previous.Rows[$y].Key -eq [string]$Current.Rows[$y].Key) {
                continue
            }
        }
        Add-PstTuiFrameLineRun -Run $runs -Row $Current.Rows[$y] -Top $y -Width $Current.Width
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
    param (
        [Parameter(Mandatory = $false)]
        [int[]]$Row
    )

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

    $runs = @(Compare-PstTuiFrame -Previous $script:PstTuiPreviousFrame -Current $current -Row $Row)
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

function Update-PstTuiMenuSelectionRow {
    <#
    .SYNOPSIS
        Redraws only the previous and current selected menu rows on the last painted frame.
    #>
    [Diagnostics.CodeAnalysis.SuppressMessageAttribute('PSUseShouldProcessForStateChangingFunctions', '', Justification = 'Updates an in-memory frame and console rows; does not change system state.')]
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Line,

        [Parameter(Mandatory = $true)]
        [int]$PreviousIndex,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $true)]
        [int]$Top,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    if ($null -eq $script:PstTuiPreviousFrame) {
        return $false
    }

    $frame = Copy-PstTuiFrame -Frame $script:PstTuiPreviousFrame
    $count = @($Line).Count
    $targets = New-Object 'System.Collections.Generic.List[int]'
    $indexes = @($PreviousIndex, $SelectedIndex)
    for ($i = 0; $i -lt $indexes.Count; $i++) {
        $itemIndex = [int]$indexes[$i]
        if ($itemIndex -lt 0 -or $itemIndex -ge $count) { continue }
        $rowTop = $Top + $itemIndex
        if ($rowTop -lt 0 -or $rowTop -ge $frame.Height) { continue }
        $selected = ($itemIndex -eq $SelectedIndex)
        $ansi = $Theme.TextAnsi
        $fg = $Theme.TextForeground
        $bg = $Theme.Background
        $keep = $false
        if ($selected) {
            $ansi = $Theme.SelectFgAnsi + $Theme.SelectBgAnsi
            $fg = $Theme.SelectForeground
            $bg = $Theme.SelectBackground
            $keep = $true
        }
        if ($keep) {
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top $rowTop -Text $Line[$itemIndex] -ForegroundColor $fg -BackgroundColor $bg -AnsiPrefix $ansi -KeepBackground
        }
        else {
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top $rowTop -Text $Line[$itemIndex] -ForegroundColor $fg -BackgroundColor $bg -AnsiPrefix $ansi
        }
        if (-not $targets.Contains($rowTop)) {
            [void]$targets.Add($rowTop)
        }
    }

    $script:PstTuiActiveFrame = $frame
    [void](Complete-PstTuiFrame -Row $targets.ToArray())
    return $true
}
