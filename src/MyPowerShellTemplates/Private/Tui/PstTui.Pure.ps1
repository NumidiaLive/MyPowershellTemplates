# Shared TUI helpers that return strings or state. No console I/O.
# Compatible with Windows PowerShell 5.1 and PowerShell 7.

function Get-PstTuiGlyph {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$CodePoint
    )

    return [string][char]$CodePoint
}

function Get-PstTuiBoxDrawingSet {
    <#
    .SYNOPSIS
        Returns box-drawing characters, falling back to ASCII when encoding cannot round-trip them.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$ForceAscii
    )

    $ascii = @{
        Horizontal  = '-'
        Vertical    = '|'
        TopLeft     = '+'
        TopRight    = '+'
        BottomLeft  = '+'
        BottomRight = '+'
        TeeLeft     = '+'
        TeeRight    = '+'
        Cross       = '+'
    }

    if ($ForceAscii) {
        return $ascii
    }

    $unicode = @{
        Horizontal  = Get-PstTuiGlyph -CodePoint 0x2500
        Vertical    = Get-PstTuiGlyph -CodePoint 0x2502
        TopLeft     = Get-PstTuiGlyph -CodePoint 0x250C
        TopRight    = Get-PstTuiGlyph -CodePoint 0x2510
        BottomLeft  = Get-PstTuiGlyph -CodePoint 0x2514
        BottomRight = Get-PstTuiGlyph -CodePoint 0x2518
        TeeLeft     = Get-PstTuiGlyph -CodePoint 0x251C
        TeeRight    = Get-PstTuiGlyph -CodePoint 0x2524
        Cross       = Get-PstTuiGlyph -CodePoint 0x253C
    }

    try {
        $encoding = [Console]::OutputEncoding
        foreach ($glyph in @($unicode.Values)) {
            $roundTrip = $encoding.GetString($encoding.GetBytes($glyph))
            if ($roundTrip -ne $glyph) {
                return $ascii
            }
        }
        return $unicode
    }
    catch {
        return $ascii
    }
}

function Test-PstTuiUnicodeAvailable {
    <#
    .SYNOPSIS
        Returns true when console output encoding is UTF-8 and can round-trip TUI glyphs.
        Fonts cannot be detected reliably; callers can force ASCII with -ForceAscii.
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param (
        [Parameter(Mandatory = $false)]
        [switch]$ForceAscii
    )

    if ($ForceAscii) {
        return $false
    }

    try {
        $encoding = [Console]::OutputEncoding
        $isUtf8 = $false
        if ($encoding.CodePage -eq 65001) {
            $isUtf8 = $true
        }
        elseif ($encoding.WebName -eq 'utf-8') {
            $isUtf8 = $true
        }
        if (-not $isUtf8) {
            return $false
        }

        $glyphs = @(
            (Get-PstTuiGlyph -CodePoint 0x25D0),
            (Get-PstTuiGlyph -CodePoint 0x280B),
            (Get-PstTuiGlyph -CodePoint 0x2500),
            (Get-PstTuiGlyph -CodePoint 0x2588),
            (Get-PstTuiGlyph -CodePoint 0x2713)
        )
        foreach ($glyph in $glyphs) {
            $roundTrip = $encoding.GetString($encoding.GetBytes($glyph))
            if ($roundTrip -ne $glyph) {
                return $false
            }
        }
        return $true
    }
    catch {
        return $false
    }
}

function Format-PstTuiPad {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowNull()]
        [AllowEmptyString()]
        [string]$Text,

        [Parameter(Mandatory = $true)]
        [int]$Width
    )

    if ($null -eq $Text) {
        $Text = ''
    }
    if ($Width -le 0) {
        return ''
    }
    if ($Text.Length -gt $Width) {
        if ($Width -le 1) {
            return $Text.Substring(0, $Width)
        }
        return ($Text.Substring(0, $Width - 1) + '>')
    }
    return $Text.PadRight($Width)
}

function Move-PstTuiMenuIndex {
    <#
    .SYNOPSIS
        Moves a menu selection index by Delta and wraps at the ends.
    #>
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [int]$Count,

        [Parameter(Mandatory = $true)]
        [int]$Delta
    )

    if ($Count -le 0) {
        return 0
    }

    $next = $Index + $Delta
    while ($next -lt 0) {
        $next += $Count
    }
    while ($next -ge $Count) {
        $next -= $Count
    }
    return $next
}

function Resolve-PstTuiRadioIndex {
    [CmdletBinding()]
    [OutputType([int])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [int]$Count
    )

    if ($Count -le 0) {
        return 0
    }
    if ($Index -lt 0) {
        return 0
    }
    if ($Index -ge $Count) {
        return ($Count - 1)
    }
    return $Index
}

function Switch-PstTuiCheckedItem {
    <#
    .SYNOPSIS
        Toggles one checkbox in a boolean array and returns a copy.
    #>
    [CmdletBinding()]
    [OutputType([bool[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [bool[]]$Checked,

        [Parameter(Mandatory = $true)]
        [int]$Index
    )

    $copy = @($Checked)
    if ($Index -ge 0 -and $Index -lt $copy.Count) {
        $copy[$Index] = -not [bool]$copy[$Index]
    }
    return [bool[]]$copy
}

function Format-PstTuiProgressBar {
    <#
    .SYNOPSIS
        Renders a classic ASCII bar or a modern Unicode block bar.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [int]$Width = 20,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Classic', 'Modern')]
        [string]$Style = 'Classic',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ($Percent -lt 0) { $Percent = 0 }
    if ($Percent -gt 100) { $Percent = 100 }
    if ($Width -lt 4) { $Width = 4 }

    $useClassic = ($Style -eq 'Classic') -or $Ascii
    if ($useClassic) {
        $filled = [int][Math]::Floor(($Percent / 100.0) * $Width)
        if ($filled -gt $Width) { $filled = $Width }
        $empty = $Width - $filled
        $bar = ('#' * $filled) + ('-' * $empty)
        return ('[{0}] {1,3}%' -f $bar, $Percent)
    }

    $partials = @(
        (Get-PstTuiGlyph -CodePoint 0x258F),
        (Get-PstTuiGlyph -CodePoint 0x258E),
        (Get-PstTuiGlyph -CodePoint 0x258D),
        (Get-PstTuiGlyph -CodePoint 0x258C),
        (Get-PstTuiGlyph -CodePoint 0x258B),
        (Get-PstTuiGlyph -CodePoint 0x258A),
        (Get-PstTuiGlyph -CodePoint 0x2589),
        (Get-PstTuiGlyph -CodePoint 0x2588)
    )
    $fullBlock = Get-PstTuiGlyph -CodePoint 0x2588
    $emptyBlock = Get-PstTuiGlyph -CodePoint 0x2591

    $units = ($Percent / 100.0) * $Width * 8
    $full = [int][Math]::Floor($units / 8)
    $remainder = [int][Math]::Floor($units) % 8
    if ($full -gt $Width) { $full = $Width }

    $bar = $fullBlock * $full
    if ($full -lt $Width -and $remainder -gt 0) {
        $bar += $partials[$remainder - 1]
        $full++
    }
    if ($full -lt $Width) {
        $bar += $emptyBlock * ($Width - $full)
    }
    return ('{0} {1,3}%' -f $bar, $Percent)
}

function Get-PstTuiSpinnerFrame {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Classic', 'Circle', 'Braille')]
        [string]$Style = 'Classic',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ($Style -eq 'Braille') {
        if ($Ascii) {
            $frames = @('[=  ]', '[ = ]', '[  =]', '[ = ]')
        }
        else {
            $frames = @(
                (Get-PstTuiGlyph -CodePoint 0x280B),
                (Get-PstTuiGlyph -CodePoint 0x2819),
                (Get-PstTuiGlyph -CodePoint 0x2839),
                (Get-PstTuiGlyph -CodePoint 0x2838),
                (Get-PstTuiGlyph -CodePoint 0x283C),
                (Get-PstTuiGlyph -CodePoint 0x2834),
                (Get-PstTuiGlyph -CodePoint 0x2826),
                (Get-PstTuiGlyph -CodePoint 0x2827),
                (Get-PstTuiGlyph -CodePoint 0x2807),
                (Get-PstTuiGlyph -CodePoint 0x280F)
            )
        }
    }
    elseif ($Style -eq 'Circle') {
        if ($Ascii) {
            $frames = @('.', 'o', 'O', 'o')
        }
        else {
            $frames = @(
                (Get-PstTuiGlyph -CodePoint 0x25D0),
                (Get-PstTuiGlyph -CodePoint 0x25D3),
                (Get-PstTuiGlyph -CodePoint 0x25D1),
                (Get-PstTuiGlyph -CodePoint 0x25D2)
            )
        }
    }
    else {
        $frames = @('|', '/', '-', '\')
    }

    $safe = $Index % $frames.Count
    if ($safe -lt 0) {
        $safe += $frames.Count
    }
    return $frames[$safe]
}

function Format-PstTuiSpinnerLine {
    <#
    .SYNOPSIS
        Formats one spinner status line. The result never contains a newline.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Classic', 'Circle', 'Braille')]
        [string]$Style = 'Classic',

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Label = 'Working...',

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Elapsed = '',

        [Parameter(Mandatory = $false)]
        [switch]$Done,

        [Parameter(Mandatory = $false)]
        [string]$DoneMarker = '',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ([string]::IsNullOrWhiteSpace($Label)) {
        $Label = 'Working...'
    }

    $marker = $DoneMarker
    if ([string]::IsNullOrWhiteSpace($marker)) {
        if ($Style -eq 'Classic' -or $Ascii) {
            $marker = '[OK]'
        }
        else {
            $marker = Get-PstTuiGlyph -CodePoint 0x2713
        }
    }

    $glyph = $marker
    if (-not $Done) {
        $glyph = Get-PstTuiSpinnerFrame -Index $Index -Style $Style -Ascii:$Ascii
    }

    $line = '{0}  {1}' -f $glyph, $Label
    if (-not [string]::IsNullOrWhiteSpace($Elapsed)) {
        $line = '{0}  {1}' -f $line, $Elapsed
    }

    $line = $line -replace '[\r\n]', ' '
    return $line
}

function Format-PstTuiBox {
    <#
    .SYNOPSIS
        Returns the lines that draw a titled box. Does not write to the console.
    #>
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Width,

        [Parameter(Mandatory = $true)]
        [int]$Height,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Title = '',

        [Parameter(Mandatory = $true)]
        [hashtable]$Box
    )

    if ($Width -lt 4 -or $Height -lt 3) {
        return [string[]]@()
    }

    $inner = $Width - 2
    $titleText = ''
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        $titleText = ' ' + $Title + ' '
        if ($titleText.Length -gt $inner) {
            $titleText = $titleText.Substring(0, $inner)
        }
    }
    $remain = $inner - $titleText.Length
    $lines = New-Object System.Collections.ArrayList
    [void]$lines.Add($Box.TopLeft + $titleText + ($Box.Horizontal * $remain) + $Box.TopRight)

    for ($row = 1; $row -lt ($Height - 1); $row++) {
        [void]$lines.Add($Box.Vertical + (' ' * $inner) + $Box.Vertical)
    }

    [void]$lines.Add($Box.BottomLeft + ($Box.Horizontal * $inner) + $Box.BottomRight)
    return [string[]]@($lines)
}

function Format-PstTuiMenu {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [int]$Width = 40
    )

    $count = @($Item).Count
    $safeIndex = Resolve-PstTuiRadioIndex -Index $SelectedIndex -Count $count
    $lines = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $count; $i++) {
        $prefix = '  '
        if ($i -eq $safeIndex) {
            $prefix = '> '
        }
        [void]$lines.Add((Format-PstTuiPad -Text ($prefix + $Item[$i]) -Width $Width))
    }
    return [string[]]$lines.ToArray()
}

function Format-PstTuiCheckboxList {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [bool[]]$Checked,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [int]$Width = 40
    )

    $count = @($Item).Count
    $safeIndex = Resolve-PstTuiRadioIndex -Index $SelectedIndex -Count $count
    $lines = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $count; $i++) {
        $mark = '[ ]'
        if ($i -lt @($Checked).Count -and [bool]$Checked[$i]) {
            $mark = '[x]'
        }
        $prefix = '  '
        if ($i -eq $safeIndex) {
            $prefix = '> '
        }
        [void]$lines.Add((Format-PstTuiPad -Text ('{0}{1} {2}' -f $prefix, $mark, $Item[$i]) -Width $Width))
    }
    return [string[]]$lines.ToArray()
}

function Format-PstTuiRadioList {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [int]$Width = 40
    )

    $count = @($Item).Count
    $safeIndex = Resolve-PstTuiRadioIndex -Index $SelectedIndex -Count $count
    $lines = New-Object 'System.Collections.Generic.List[string]'
    for ($i = 0; $i -lt $count; $i++) {
        $mark = '( )'
        if ($i -eq $safeIndex) {
            $mark = '(*)'
        }
        $prefix = '  '
        if ($i -eq $safeIndex) {
            $prefix = '> '
        }
        [void]$lines.Add((Format-PstTuiPad -Text ('{0}{1} {2}' -f $prefix, $mark, $Item[$i]) -Width $Width))
    }
    return [string[]]$lines.ToArray()
}

function Format-PstTuiTable {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [string[]]$Header,

        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [object[]]$Row,

        [Parameter(Mandatory = $false)]
        [int[]]$ColumnWidth,

        [Parameter(Mandatory = $true)]
        [hashtable]$Box
    )

    $columnCount = @($Header).Count
    if ($columnCount -le 0) {
        return [string[]]@()
    }

    $widths = @()
    for ($c = 0; $c -lt $columnCount; $c++) {
        $width = 8
        if ($ColumnWidth -and $c -lt $ColumnWidth.Count -and $ColumnWidth[$c] -gt 0) {
            $width = $ColumnWidth[$c]
        }
        else {
            $headerLen = ([string]$Header[$c]).Length
            if ($headerLen -gt $width) { $width = $headerLen }
        }
        $widths += $width
    }

    $joinRow = {
        param($Cells)
        $parts = @()
        for ($c = 0; $c -lt $columnCount; $c++) {
            $text = ''
            if ($c -lt @($Cells).Count) {
                $text = [string]$Cells[$c]
            }
            $parts += Format-PstTuiPad -Text $text -Width $widths[$c]
        }
        return ($Box.Vertical + ($parts -join $Box.Vertical) + $Box.Vertical)
    }

    $rule = {
        param($Left, $Mid, $Right)
        $chunks = @()
        foreach ($width in $widths) {
            $chunks += ($Box.Horizontal * $width)
        }
        return ($Left + ($chunks -join $Mid) + $Right)
    }

    $lines = @()
    $lines += & $rule $Box.TopLeft $Box.TeeRight $Box.TopRight
    $lines += & $joinRow $Header
    $lines += & $rule $Box.TeeLeft $Box.Cross $Box.TeeRight
    foreach ($item in @($Row)) {
        $cells = @()
        if ($item -is [System.Array]) {
            $cells = @($item)
        }
        else {
            foreach ($name in @($Header)) {
                if ($item.PSObject.Properties.Name -contains $name) {
                    $cells += [string]$item.$name
                }
                else {
                    $cells += ''
                }
            }
        }
        $lines += & $joinRow $cells
    }
    $lines += & $rule $Box.BottomLeft $Box.TeeRight $Box.BottomRight
    return [string[]]$lines
}

function Format-PstTuiStatusBar {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Hint = '',

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Message = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 80
    )

    $text = ' ' + $Hint
    if (-not [string]::IsNullOrWhiteSpace($Message)) {
        $text = ' ' + $Message + '  |  ' + $Hint
    }
    return (Format-PstTuiPad -Text $text -Width $Width)
}

function Format-PstTuiInputField {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Value = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 40,

        [Parameter(Mandatory = $false)]
        [string]$Caret = '_'
    )

    if ($null -eq $Value) {
        $Value = ''
    }
    return (Format-PstTuiPad -Text ($Value + $Caret) -Width $Width)
}

function Test-PstTuiInputValue {
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Value,

        [Parameter(Mandatory = $false)]
        [switch]$Mandatory,

        [Parameter(Mandatory = $false)]
        [string]$Pattern,

        [Parameter(Mandatory = $false)]
        [string[]]$ValidateSet
    )

    $text = ''
    if ($null -ne $Value) {
        $text = $Value.Trim()
    }

    if ($Mandatory -and [string]::IsNullOrWhiteSpace($text)) {
        return @{
            IsValid = $false
            Value   = $text
            Message = 'A value is required.'
        }
    }

    if (-not [string]::IsNullOrWhiteSpace($Pattern) -and -not [string]::IsNullOrWhiteSpace($text)) {
        if ($text -notmatch $Pattern) {
            return @{
                IsValid = $false
                Value   = $text
                Message = ("'{0}' does not match the required pattern." -f $text)
            }
        }
    }

    if ($ValidateSet -and @($ValidateSet).Count -gt 0 -and -not [string]::IsNullOrWhiteSpace($text)) {
        $canonical = $null
        foreach ($candidate in @($ValidateSet)) {
            if ($candidate -eq $text) {
                $canonical = $candidate
                break
            }
        }
        if (-not $canonical) {
            foreach ($candidate in @($ValidateSet)) {
                if ([string]::Equals($candidate, $text, [System.StringComparison]::OrdinalIgnoreCase)) {
                    $canonical = $candidate
                    break
                }
            }
        }
        if (-not $canonical) {
            return @{
                IsValid = $false
                Value   = $text
                Message = ("'{0}' is not one of: {1}." -f $text, (@($ValidateSet) -join ', '))
            }
        }
        $text = $canonical
    }

    return @{
        IsValid = $true
        Value   = $text
        Message = ''
    }
}

function Test-PstTuiPowerShell7 {
    [CmdletBinding()]
    [OutputType([bool])]
    param ()

    return ($PSVersionTable.PSVersion.Major -ge 7)
}

function Resolve-PstTuiStyle {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('Terminal', 'Classic', 'Modern', 'Auto')]
        [string]$Style = 'Auto',

        [Parameter(Mandatory = $false)]
        [bool]$UseVirtualTerminal = $false
    )

    if ($Style -eq 'Classic') {
        return 'Classic'
    }
    if ($Style -eq 'Modern') {
        if ((Test-PstTuiPowerShell7) -and $UseVirtualTerminal) {
            return 'Modern'
        }
        return 'Terminal'
    }
    if ($Style -eq 'Terminal' -or $Style -eq 'Auto') {
        return 'Terminal'
    }
    return 'Terminal'
}

function Get-PstTuiContrastPair {
    <#
    .SYNOPSIS
        Swaps host foreground and background for a selected row, never leaving fg equal to bg.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $false)]
        [ConsoleColor]$HostForeground = [ConsoleColor]::Gray,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$HostBackground = [ConsoleColor]::Black
    )

    $selectFg = $HostBackground
    $selectBg = $HostForeground
    if ($selectFg -eq $selectBg) {
        $selectFg = [ConsoleColor]::Black
        $selectBg = [ConsoleColor]::Gray
        if ($HostBackground -eq [ConsoleColor]::Gray -or $HostBackground -eq [ConsoleColor]::White) {
            $selectFg = [ConsoleColor]::White
            $selectBg = [ConsoleColor]::Black
        }
    }

    return @{
        Foreground = $selectFg
        Background = $selectBg
    }
}

function Get-PstTuiTheme {
    <#
    .SYNOPSIS
        Returns colour and glyph settings for Classic or Modern rendering.
        Falls back to Classic ConsoleColor values when VT or PS7 features are unavailable.
    #>
    [CmdletBinding()]
    [OutputType([hashtable])]
    param (
        [Parameter(Mandatory = $false)]
        [ValidateSet('Terminal', 'Classic', 'Modern', 'Auto')]
        [string]$Style = 'Auto',

        [Parameter(Mandatory = $false)]
        [switch]$ForceAscii,

        [Parameter(Mandatory = $false)]
        [bool]$UseVirtualTerminal = $false,

        [Parameter(Mandatory = $false)]
        [bool]$UseTrueColor = $false,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$HostForeground = [ConsoleColor]::Gray,

        [Parameter(Mandatory = $false)]
        [ConsoleColor]$HostBackground = [ConsoleColor]::Black
    )

    $resolved = Resolve-PstTuiStyle -Style $Style -UseVirtualTerminal $UseVirtualTerminal
    $useModern = ($resolved -eq 'Modern')
    $useTerminal = ($resolved -eq 'Terminal')
    $useClassic = ($resolved -eq 'Classic')
    # VT is a host capability. Windows PowerShell 5.1 can emit ANSI when the console supports it.
    $useVt = $UseVirtualTerminal -and ($useModern -or $useTerminal -or $useClassic)
    $useAscii = [bool]$ForceAscii -or -not (Test-PstTuiUnicodeAvailable)
    $box = Get-PstTuiBoxDrawingSet -ForceAscii:$useAscii

    $theme = @{
        Style               = $resolved
        UseVirtualTerminal  = $useVt
        UseTrueColor        = ($useVt -and $UseTrueColor)
        PreserveBackground  = $useTerminal
        UseAscii            = $useAscii
        Box                 = $box
        ProgressStyle       = $(if ($useModern -and -not $useAscii) { 'Modern' } else { 'Classic' })
        SpinnerStyle        = $(if ($useVt -and -not $useAscii) { 'Circle' } else { 'Classic' })
        TitleForeground     = [ConsoleColor]::Cyan
        TextForeground      = [ConsoleColor]::White
        AccentForeground    = [ConsoleColor]::Yellow
        WarningForeground   = [ConsoleColor]::Yellow
        ErrorForeground     = [ConsoleColor]::Red
        SelectForeground    = [ConsoleColor]::Black
        SelectBackground    = [ConsoleColor]::Gray
        StatusForeground    = [ConsoleColor]::Black
        StatusBackground    = [ConsoleColor]::Gray
        Background          = [ConsoleColor]::DarkBlue
        WarningAnsi         = ''
        ErrorAnsi           = ''
        TitleAnsi           = ''
        TextAnsi            = ''
        AccentAnsi          = ''
        SelectFgAnsi        = ''
        SelectBgAnsi        = ''
        SelectReverse       = $false
        StatusFgAnsi        = ''
        StatusBgAnsi        = ''
        BarAnsi             = ''
        ResetAnsi           = ''
        HostForeground      = $HostForeground
        HostBackground      = $HostBackground
    }

    if ($useTerminal) {
        $pair = Get-PstTuiContrastPair -HostForeground $HostForeground -HostBackground $HostBackground
        $theme.SelectForeground = $pair.Foreground
        $theme.SelectBackground = $pair.Background
        $theme.SelectReverse = $true
        if ($useVt) {
            $esc = [char]27
            $theme.SelectFgAnsi = ('{0}[1m{0}[7m' -f $esc)
            $theme.SelectBgAnsi = ''
        }
    }

    if ($useVt) {
        $esc = [char]27
        $theme.ResetAnsi = '{0}[0m' -f $esc
        if ($useClassic) {
            $theme.TitleAnsi = '{0}[44m{0}[36m' -f $esc
            $theme.TextAnsi = '{0}[44m{0}[37m' -f $esc
            $theme.AccentAnsi = '{0}[44m{0}[33m' -f $esc
            $theme.WarningAnsi = '{0}[44m{0}[33m' -f $esc
            $theme.ErrorAnsi = '{0}[44m{0}[31m' -f $esc
            $theme.SelectFgAnsi = '{0}[47m{0}[30m' -f $esc
            $theme.SelectBgAnsi = ''
            $theme.StatusFgAnsi = '{0}[47m{0}[30m' -f $esc
            $theme.StatusBgAnsi = ''
            $theme.BarAnsi = '{0}[44m{0}[33m' -f $esc
        }
        elseif ($useTerminal) {
            $theme.SelectFgAnsi = '{0}[1m{0}[7m' -f $esc
            $theme.SelectBgAnsi = ''
        }
        try {
            $psStyle = Get-Variable -Name PSStyle -ErrorAction Stop
            if ($psStyle -and $psStyle.Value -and -not $useClassic) {
                $styleValue = $psStyle.Value
                $theme.ResetAnsi = [string]$styleValue.Reset
                if ($UseTrueColor) {
                    $theme.TitleAnsi = [string]$styleValue.Foreground.FromRgb(120, 220, 255)
                    $theme.TextAnsi = [string]$styleValue.Foreground.FromRgb(230, 230, 230)
                    $theme.AccentAnsi = [string]$styleValue.Foreground.FromRgb(255, 210, 90)
                    if (-not $useTerminal) {
                        $theme.SelectFgAnsi = [string]$styleValue.Foreground.FromRgb(20, 24, 32)
                        $theme.SelectBgAnsi = [string]$styleValue.Background.FromRgb(120, 220, 255)
                    }
                    $theme.StatusFgAnsi = [string]$styleValue.Foreground.FromRgb(20, 24, 32)
                    $theme.StatusBgAnsi = [string]$styleValue.Background.FromRgb(180, 190, 210)
                    $theme.BarAnsi = [string]$styleValue.Foreground.FromRgb(90, 200, 140)
                    $theme.WarningAnsi = [string]$styleValue.Foreground.FromRgb(255, 196, 72)
                    $theme.ErrorAnsi = [string]$styleValue.Foreground.FromRgb(255, 110, 110)
                }
                else {
                    $theme.TitleAnsi = [string]$styleValue.Foreground.Cyan
                    $theme.TextAnsi = [string]$styleValue.Foreground.White
                    $theme.AccentAnsi = [string]$styleValue.Foreground.Yellow
                    if (-not $useTerminal) {
                        $theme.SelectFgAnsi = [string]$styleValue.Foreground.Black
                        $theme.SelectBgAnsi = [string]$styleValue.Background.Cyan
                    }
                    $theme.StatusFgAnsi = [string]$styleValue.Foreground.Black
                    $theme.StatusBgAnsi = [string]$styleValue.Background.White
                    $theme.BarAnsi = [string]$styleValue.Foreground.Green
                    $theme.WarningAnsi = [string]$styleValue.Foreground.Yellow
                    $theme.ErrorAnsi = [string]$styleValue.Foreground.Red
                    if (-not $useTerminal) {
                        $theme.SelectBackground = [ConsoleColor]::Cyan
                    }
                }
            }
        }
        catch {
            if ($useModern) {
                $theme.Style = 'Terminal'
                $theme.UseVirtualTerminal = $false
                $theme.UseTrueColor = $false
                $theme.PreserveBackground = $true
                $theme.ProgressStyle = 'Classic'
                $theme.SpinnerStyle = 'Classic'
                $theme.UseAscii = $true
                $theme.Box = Get-PstTuiBoxDrawingSet -ForceAscii
                $pair = Get-PstTuiContrastPair -HostForeground $HostForeground -HostBackground $HostBackground
                $theme.SelectForeground = $pair.Foreground
                $theme.SelectBackground = $pair.Background
                $theme.SelectReverse = $true
                $theme.SelectFgAnsi = ''
                $theme.SelectBgAnsi = ''
            }
        }
    }

    return $theme
}
