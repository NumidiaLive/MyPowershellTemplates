# Pure inline gallery formatters. No console I/O.
# Compatible with Windows PowerShell 5.1 and PowerShell 7.

function Get-PstInlineSpinnerStyle {
    [CmdletBinding()]
    [OutputType([string[]])]
    param ()

    return [string[]]@(
        'Classic', 'Circle', 'Braille', 'Dots', 'Line', 'Arc', 'Bounce',
        'Pulse', 'Clock', 'Moon', 'Arrows', 'Star', 'Toggle', 'Box'
    )
}

function Get-PstInlineSpinnerFrame {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $true)]
        [string]$Style,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $useAscii = [bool]$Ascii -or -not (Test-PstTuiUnicodeAvailable)
    $frames = @()

    switch ($Style) {
        'Classic' { $frames = @('|', '/', '-', '\') }
        'Circle' {
            if ($useAscii) { $frames = @('.', 'o', 'O', 'o') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x25D0),
                    (Get-PstTuiGlyph -CodePoint 0x25D3),
                    (Get-PstTuiGlyph -CodePoint 0x25D1),
                    (Get-PstTuiGlyph -CodePoint 0x25D2)
                )
            }
        }
        'Braille' {
            if ($useAscii) { $frames = @('[=  ]', '[ = ]', '[  =]', '[ = ]') }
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
        'Dots' {
            if ($useAscii) { $frames = @('.  ', '.. ', '...', ' ..', '  .', '   ') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x2801),
                    (Get-PstTuiGlyph -CodePoint 0x2803),
                    (Get-PstTuiGlyph -CodePoint 0x2807),
                    (Get-PstTuiGlyph -CodePoint 0x280F),
                    (Get-PstTuiGlyph -CodePoint 0x281F),
                    (Get-PstTuiGlyph -CodePoint 0x283F)
                )
            }
        }
        'Line' { $frames = @('---', '--=', '-==', '===', '==-', '=--') }
        'Arc' {
            if ($useAscii) { $frames = @('.', '''', '`', ',') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x25DC),
                    (Get-PstTuiGlyph -CodePoint 0x25DD),
                    (Get-PstTuiGlyph -CodePoint 0x25DE),
                    (Get-PstTuiGlyph -CodePoint 0x25DF)
                )
            }
        }
        'Bounce' { $frames = @('[==    ]', '[ ==   ]', '[  ==  ]', '[   == ]', '[    ==]', '[   == ]', '[  ==  ]', '[ ==   ]') }
        'Pulse' {
            if ($useAscii) { $frames = @('.', ':', '-', '=', '+', '*', '#', '*', '+', '=', '-', ':') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x2581),
                    (Get-PstTuiGlyph -CodePoint 0x2582),
                    (Get-PstTuiGlyph -CodePoint 0x2583),
                    (Get-PstTuiGlyph -CodePoint 0x2584),
                    (Get-PstTuiGlyph -CodePoint 0x2585),
                    (Get-PstTuiGlyph -CodePoint 0x2586),
                    (Get-PstTuiGlyph -CodePoint 0x2587),
                    (Get-PstTuiGlyph -CodePoint 0x2588),
                    (Get-PstTuiGlyph -CodePoint 0x2587),
                    (Get-PstTuiGlyph -CodePoint 0x2586),
                    (Get-PstTuiGlyph -CodePoint 0x2585),
                    (Get-PstTuiGlyph -CodePoint 0x2584)
                )
            }
        }
        'Clock' {
            if ($useAscii) { $frames = @('-', '\', '|', '/') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x25F4),
                    (Get-PstTuiGlyph -CodePoint 0x25F7),
                    (Get-PstTuiGlyph -CodePoint 0x25F6),
                    (Get-PstTuiGlyph -CodePoint 0x25F5)
                )
            }
        }
        'Moon' {
            if ($useAscii) { $frames = @(' ', '.', 'o', 'O', '@', 'O', 'o', '.') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x25CB),
                    (Get-PstTuiGlyph -CodePoint 0x25D0),
                    (Get-PstTuiGlyph -CodePoint 0x25D1),
                    (Get-PstTuiGlyph -CodePoint 0x25CF),
                    (Get-PstTuiGlyph -CodePoint 0x25D1),
                    (Get-PstTuiGlyph -CodePoint 0x25D0)
                )
            }
        }
        'Arrows' {
            if ($useAscii) { $frames = @('<', '^', '>', 'v') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x2190),
                    (Get-PstTuiGlyph -CodePoint 0x2196),
                    (Get-PstTuiGlyph -CodePoint 0x2191),
                    (Get-PstTuiGlyph -CodePoint 0x2197),
                    (Get-PstTuiGlyph -CodePoint 0x2192),
                    (Get-PstTuiGlyph -CodePoint 0x2198),
                    (Get-PstTuiGlyph -CodePoint 0x2193),
                    (Get-PstTuiGlyph -CodePoint 0x2199)
                )
            }
        }
        'Star' {
            if ($useAscii) { $frames = @('+', 'x', '*', 'x') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x2736),
                    (Get-PstTuiGlyph -CodePoint 0x2738),
                    (Get-PstTuiGlyph -CodePoint 0x2739),
                    (Get-PstTuiGlyph -CodePoint 0x273A)
                )
            }
        }
        'Toggle' {
            if ($useAscii) { $frames = @('[ ]', '[=]', '[ ]', '[#]') }
            else {
                $frames = @(
                    (Get-PstTuiGlyph -CodePoint 0x25A1),
                    (Get-PstTuiGlyph -CodePoint 0x25A3),
                    (Get-PstTuiGlyph -CodePoint 0x25A0),
                    (Get-PstTuiGlyph -CodePoint 0x25A3)
                )
            }
        }
        'Box' {
            if ($useAscii) { $frames = @('[*   ]', '[ *  ]', '[  * ]', '[   *]', '[  * ]', '[ *  ]') }
            else {
                $frames = @(
                    ('[' + (Get-PstTuiGlyph -CodePoint 0x25A0) + '   ]'),
                    ('[ ' + (Get-PstTuiGlyph -CodePoint 0x25A0) + '  ]'),
                    ('[  ' + (Get-PstTuiGlyph -CodePoint 0x25A0) + ' ]'),
                    ('[   ' + (Get-PstTuiGlyph -CodePoint 0x25A0) + ']'),
                    ('[  ' + (Get-PstTuiGlyph -CodePoint 0x25A0) + ' ]'),
                    ('[ ' + (Get-PstTuiGlyph -CodePoint 0x25A0) + '  ]')
                )
            }
        }
        default { $frames = @('|', '/', '-', '\') }
    }

    $safe = $Index % $frames.Count
    if ($safe -lt 0) { $safe += $frames.Count }
    return [string]$frames[$safe]
}

function Format-PstInlineSpinnerGallery {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Index,

        [Parameter(Mandatory = $false)]
        [string]$Elapsed = '',

        [Parameter(Mandatory = $false)]
        [switch]$Done,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add('Inline spinners')
    [void]$lines.Add('Each glyph rewrites the same line. This is not a progress bar.')
    foreach ($style in @(Get-PstInlineSpinnerStyle)) {
        $glyph = Get-PstInlineSpinnerFrame -Index $Index -Style $style -Ascii:$Ascii
        if ($Done) {
            if ($Ascii -or -not (Test-PstTuiUnicodeAvailable)) { $glyph = '[OK]' }
            else { $glyph = Get-PstTuiGlyph -CodePoint 0x2713 }
        }
        $label = 'Working...'
        $line = '{0,-8} {1,-12} {2}' -f $glyph, $label, $style
        if (-not [string]::IsNullOrWhiteSpace($Elapsed)) {
            $line = '{0}  {1}' -f $line, $Elapsed
        }
        [void]$lines.Add($line)
    }
    return [string[]]$lines.ToArray()
}

function Format-PstInlineProgressVariant {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Percent,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Block', 'Smooth', 'Gradient', 'Percent', 'Eta', 'Bounce')]
        [string]$Style = 'Block',

        [Parameter(Mandatory = $false)]
        [string]$Label = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 16,

        [Parameter(Mandatory = $false)]
        [int]$Tick = 0,

        [Parameter(Mandatory = $false)]
        [string]$Detail = '',

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ($Percent -lt 0) { $Percent = 0 }
    if ($Percent -gt 100) { $Percent = 100 }
    if ($Width -lt 6) { $Width = 6 }

    $bar = ''
    switch ($Style) {
        'Smooth' {
            $bar = Format-PstTuiProgressBar -Percent $Percent -Width $Width -Style Modern -Ascii:$Ascii
        }
        'Gradient' {
            $filled = [int][Math]::Floor(($Percent / 100.0) * $Width)
            if ($filled -gt $Width) { $filled = $Width }
            $shade = '#'
            $mid = '='
            $light = '-'
            if (-not $Ascii -and (Test-PstTuiUnicodeAvailable)) {
                $shade = Get-PstTuiGlyph -CodePoint 0x2588
                $mid = Get-PstTuiGlyph -CodePoint 0x2593
                $light = Get-PstTuiGlyph -CodePoint 0x2591
            }
            $chars = ''
            for ($i = 0; $i -lt $Width; $i++) {
                if ($i -lt ($filled - 1)) { $chars += $shade }
                elseif ($i -lt $filled) { $chars += $mid }
                else { $chars += $light }
            }
            $bar = ('[{0}] {1,3}%' -f $chars, $Percent)
        }
        'Percent' {
            $bar = ('{0,3}%' -f $Percent)
        }
        'Eta' {
            $base = Format-PstTuiProgressBar -Percent $Percent -Width $Width -Style Classic -Ascii
            if ([string]::IsNullOrWhiteSpace($Detail)) {
                $bar = $base
            }
            else {
                $bar = '{0}  {1}' -f $base, $Detail
            }
        }
        'Bounce' {
            $span = $Width - 3
            if ($span -lt 1) { $span = 1 }
            $cycle = $span * 2
            $pos = $Tick % $cycle
            if ($pos -ge $span) { $pos = $cycle - $pos }
            $cells = @()
            for ($i = 0; $i -lt $Width; $i++) { $cells += ' ' }
            $mark = '='
            if (-not $Ascii -and (Test-PstTuiUnicodeAvailable)) {
                $mark = Get-PstTuiGlyph -CodePoint 0x2588
            }
            for ($i = 0; $i -lt 3 -and ($pos + $i) -lt $Width; $i++) {
                $cells[$pos + $i] = $mark
            }
            $bar = ('[{0}]' -f (-join $cells))
        }
        default {
            $bar = Format-PstTuiProgressBar -Percent $Percent -Width $Width -Style Classic -Ascii
        }
    }

    if ([string]::IsNullOrWhiteSpace($Label)) {
        return $bar
    }
    return ('{0}  {1}' -f $Label, $bar)
}

function Format-PstInlineTaskList {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Name,

        [Parameter(Mandatory = $true)]
        [string[]]$Status,

        [Parameter(Mandatory = $false)]
        [int]$Tick = 0,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add('Install tasks')
    $ok = '[OK]'
    $bad = '[X]'
    $wait = '[ ]'
    if (-not $Ascii -and (Test-PstTuiUnicodeAvailable)) {
        $ok = Get-PstTuiGlyph -CodePoint 0x2713
        $bad = Get-PstTuiGlyph -CodePoint 0x2717
    }
    for ($i = 0; $i -lt @($Name).Count; $i++) {
        $state = 'Pending'
        if ($i -lt @($Status).Count) { $state = [string]$Status[$i] }
        $mark = $wait
        if ($state -eq 'Running') {
            $mark = Get-PstInlineSpinnerFrame -Index $Tick -Style 'Braille' -Ascii:$Ascii
        }
        elseif ($state -eq 'Done') { $mark = $ok }
        elseif ($state -eq 'Failed') { $mark = $bad }
        [void]$lines.Add(('{0}  {1}' -f $mark, $Name[$i]))
    }
    return [string[]]$lines.ToArray()
}

function Format-PstInlineRadio {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string[]]$Item,

        [Parameter(Mandatory = $true)]
        [int]$SelectedIndex,

        [Parameter(Mandatory = $false)]
        [string]$Title = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 60
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (-not [string]::IsNullOrWhiteSpace($Title)) {
        [void]$lines.Add((Format-PstTuiPad -Text $Title -Width $Width))
    }
    foreach ($line in @(Format-PstTuiRadioList -Item $Item -SelectedIndex $SelectedIndex -Width $Width)) {
        [void]$lines.Add($line)
    }
    [void]$lines.Add((Format-PstTuiPad -Text 'Up/Down Move  Enter Select  Esc Cancel' -Width $Width))
    return [string[]]$lines.ToArray()
}

function Format-PstInlineInput {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Prompt,

        [Parameter(Mandatory = $false)]
        [AllowEmptyString()]
        [string]$Value = '',

        [Parameter(Mandatory = $false)]
        [string]$ErrorText = '',

        [Parameter(Mandatory = $false)]
        [int]$Width = 60
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add((Format-PstTuiPad -Text $Prompt -Width $Width))
    [void]$lines.Add((Format-PstTuiPad -Text ('> ' + $Value + '_') -Width $Width))
    $hint = 'Type  Enter Accept  Esc Cancel'
    if (-not [string]::IsNullOrWhiteSpace($ErrorText)) {
        $hint = $ErrorText
    }
    [void]$lines.Add((Format-PstTuiPad -Text $hint -Width $Width))
    return [string[]]$lines.ToArray()
}

function Format-PstInlineMessage {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Message,

        [Parameter(Mandatory = $false)]
        [ValidateSet('Info', 'Warn', 'Error')]
        [string]$Kind = 'Info',

        [Parameter(Mandatory = $false)]
        [int]$Width = 48,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    if ($Width -lt 16) { $Width = 16 }
    $box = Get-PstTuiBoxDrawingSet -ForceAscii:$Ascii
    $inner = $Width - 4
    $title = $Kind.ToUpperInvariant()
    $rule = $box.Horizontal * ($Width - 2)
    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add(($box.TopLeft + $rule + $box.TopRight))
    [void]$lines.Add(($box.Vertical + ' ' + (Format-PstTuiPad -Text $title -Width $inner) + ' ' + $box.Vertical))
    [void]$lines.Add(($box.TeeLeft + $rule + $box.TeeRight))
    $text = $Message
    while ($text.Length -gt 0) {
        $take = $inner
        if ($text.Length -lt $take) { $take = $text.Length }
        $chunk = $text.Substring(0, $take)
        $text = $text.Substring($take)
        [void]$lines.Add(($box.Vertical + ' ' + (Format-PstTuiPad -Text $chunk -Width $inner) + ' ' + $box.Vertical))
    }
    if ($Message.Length -eq 0) {
        [void]$lines.Add(($box.Vertical + ' ' + (Format-PstTuiPad -Text '' -Width $inner) + ' ' + $box.Vertical))
    }
    [void]$lines.Add(($box.BottomLeft + $rule + $box.BottomRight))
    return [string[]]$lines.ToArray()
}

function Format-PstInlinePanel {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Value,

        [Parameter(Mandatory = $false)]
        [string]$Title = 'Details'
    )

    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add($Title)
    foreach ($key in @($Value.Keys | Sort-Object)) {
        [void]$lines.Add(('{0,-12} {1}' -f $key, $Value[$key]))
    }
    return [string[]]$lines.ToArray()
}

function Format-PstInlineStatusBar {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Text,

        [Parameter(Mandatory = $false)]
        [int]$Tick = 0,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $glyph = Get-PstInlineSpinnerFrame -Index $Tick -Style 'Dots' -Ascii:$Ascii
    return ('{0}  {1}  Esc Back' -f $glyph, $Text)
}

function Format-PstInlineCountdown {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [int]$Remaining
    )

    if ($Remaining -le 0) {
        return 'Countdown finished'
    }
    return ('Starting in {0}...' -f $Remaining)
}

function Format-PstInlineLogTail {
    [CmdletBinding()]
    [OutputType([string[]])]
    param (
        [Parameter(Mandatory = $true)]
        [AllowEmptyCollection()]
        [AllowEmptyString()]
        [string[]]$Line,

        [Parameter(Mandatory = $false)]
        [int]$Count = 4
    )

    if ($Count -lt 1) { $Count = 1 }
    $source = @($Line)
    $start = 0
    if ($source.Count -gt $Count) {
        $start = $source.Count - $Count
    }
    $lines = New-Object 'System.Collections.Generic.List[string]'
    [void]$lines.Add(('Log tail  last {0}' -f $Count))
    for ($i = $start; $i -lt $source.Count; $i++) {
        [void]$lines.Add([string]$source[$i])
    }
    while ($lines.Count -lt ($Count + 1)) {
        [void]$lines.Add('')
    }
    return [string[]]$lines.ToArray()
}

function Format-PstInlineTypewriter {
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Text,

        [Parameter(Mandatory = $true)]
        [int]$Visible
    )

    if ($Visible -lt 0) { $Visible = 0 }
    if ($Visible -gt $Text.Length) { $Visible = $Text.Length }
    return ($Text.Substring(0, $Visible) + '_')
}
