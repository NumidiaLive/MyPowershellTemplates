function Format-PstTuiShowcaseDemoFrame {
    <#
    .SYNOPSIS
        Renders one showcase demo into an off-screen frame and returns the frame text.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [int]$Tick = 0,

        [Parameter(Mandatory = $false)]
        [int]$Width = 80,

        [Parameter(Mandatory = $false)]
        [int]$Height = 24
    )

    $frame = New-PstTuiFrame -Width $Width -Height $Height -Theme $Theme
    $boxLines = @(Format-PstTuiBox -Width ($Width - 1) -Height ($Height - 2) -Title ($Name + ' demo') -Box $Theme.Box)
    for ($i = 0; $i -lt $boxLines.Count; $i++) {
        Set-PstTuiFrameText -Frame $frame -Left 0 -Top $i -Text $boxLines[$i] -ForegroundColor $Theme.TitleForeground -BackgroundColor $Theme.Background -AnsiPrefix $Theme.TitleAnsi
    }

    switch ($Name) {
        'Menu' {
            $lines = @(Format-PstTuiMenu -Item @('Build module', 'Run tests', 'Open docs', 'Back') -SelectedIndex 0 -Width ($Width - 5))
            for ($i = 0; $i -lt $lines.Count; $i++) {
                Set-PstTuiFrameText -Frame $frame -Left 2 -Top (3 + $i) -Text $lines[$i] -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
            }
        }
        'Progress' {
            $bar = Format-PstTuiProgressBar -Percent 50 -Width 24 -Style Classic
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 4 -Text $bar -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background
        }
        'Spinner' {
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 3 -Text 'Each glyph rewrites the same line. This is not a progress bar.' -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
            $row = 5
            $ascii = $false
            if ($Theme.ContainsKey('UseAscii')) { $ascii = [bool]$Theme.UseAscii }
            foreach ($style in @('Classic', 'Circle', 'Braille')) {
                $label = $style
                if ($ascii -and $style -ne 'Classic') {
                    $label = $style + ' (ASCII fallback)'
                }
                $line = Format-PstTuiSpinnerLine -Index $Tick -Style $style -Label ('Working...  ' + $label) -Ascii:$ascii
                Set-PstTuiFrameText -Frame $frame -Left 2 -Top $row -Text $line -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background
                $row++
            }
        }
        'Theme' {
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 3 -Text 'Swatches' -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 4 -Text ' Text  Accent  Select  Warn  Error' -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
            $border = @(Format-PstTuiBox -Width 28 -Height 3 -Title 'Border' -Box $Theme.Box)
            for ($i = 0; $i -lt $border.Count; $i++) {
                Set-PstTuiFrameText -Frame $frame -Left 2 -Top (6 + $i) -Text $border[$i] -ForegroundColor $Theme.TitleForeground -BackgroundColor $Theme.Background
            }
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 10 -Text '> Selected row' -ForegroundColor $Theme.SelectForeground -BackgroundColor $Theme.SelectBackground -AnsiPrefix ($Theme.SelectFgAnsi + $Theme.SelectBgAnsi) -KeepBackground
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 11 -Text '  Unselected row' -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
            $bar = Format-PstTuiProgressBar -Percent 50 -Width 20 -Style Classic
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 13 -Text ('Progress  ' + $bar) -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background
            $themeAscii = $false
            if ($Theme.ContainsKey('UseAscii')) { $themeAscii = [bool]$Theme.UseAscii }
            $spin = Format-PstTuiSpinnerLine -Index $Tick -Style $Theme.SpinnerStyle -Label 'Working...' -Ascii:$themeAscii
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 14 -Text ('Spinner   ' + $spin) -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 16 -Text ('VT: False   Truecolour: False   Style: ' + $Theme.Style) -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
        }
        default {
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 3 -Text ('Demo ' + $Name) -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background
        }
    }

    return (Get-PstTuiFrameText -Frame $frame)
}

function Show-PstTuiShowcaseDemo {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5

    switch ($Name) {
        'Menu' {
            $null = Show-PstTuiMenu -Item @('Build module', 'Run tests', 'Open docs', 'Back') -Theme $Theme -Title 'Menu demo'
        }
        'SubMenu' {
            $running = $true
            while ($running) {
                $choice = Show-PstTuiMenu -Item @('Tools', 'Help', 'Back') -Theme $Theme -Title 'Sub-menu demo'
                if ($choice -lt 0 -or $choice -eq 2) {
                    $running = $false
                }
                elseif ($choice -eq 0) {
                    $null = Show-PstTuiMenu -Item @('Format', 'Analyze', 'Back') -Theme $Theme -Title 'Tools'
                }
                else {
                    Show-PstTuiMessage -Message 'Nested menus keep a Back item and honour Esc.' -Theme $Theme -Title 'Help'
                }
            }
        }
        'Checkbox' {
            $null = Show-PstTuiCheckboxList -Item @('Public', 'Private', 'Tests', 'Docs') -Checked @($true, $true, $false, $false) -Theme $Theme -Title 'Checkbox demo'
        }
        'Radio' {
            $null = Show-PstTuiRadioList -Item @('Basic', 'Standard', 'Advanced') -Theme $Theme -Title 'Radio demo'
        }
        'Progress' {
            $painted = $false
            for ($percent = 0; $percent -le 100; $percent += 10) {
                $ascii = ($Theme.ProgressStyle -eq 'Classic')
                if ($Theme.ContainsKey('UseAscii') -and $Theme.UseAscii) { $ascii = $true }
                $bar = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style $Theme.ProgressStyle -Ascii:$ascii
                $classic = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style Classic
                $modernAscii = ($Theme.Style -eq 'Classic') -or ($Theme.ContainsKey('UseAscii') -and $Theme.UseAscii)
                $modern = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style Modern -Ascii:$modernAscii
                $barLine = Format-PstTuiPad -Text $bar -Width $width
                $classicLine = Format-PstTuiPad -Text ('Classic: ' + $classic) -Width $width
                $modernLine = Format-PstTuiPad -Text ('Modern:  ' + $modern) -Width $width
                $updated = $false
                if ($painted) {
                    $updated = Update-PstTuiPreviousFrameRow -Top @(4, 6, 7) -Text @($barLine, $classicLine, $modernLine) -Theme $Theme -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -AnsiPrefix $Theme.TextAnsi
                }
                if (-not $updated) {
                    Show-PstTuiFrameChrome -Theme $Theme -Title 'Progress demo' -Breadcrumb ('Style: ' + $Theme.ProgressStyle) -StatusHint 'Any key skips  |  wait for the bar'
                    Write-PstTuiAt -Left 2 -Top 4 -Text $barLine -AnsiPrefix $Theme.BarAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    Write-PstTuiAt -Left 2 -Top 6 -Text $classicLine -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    Write-PstTuiAt -Left 2 -Top 7 -Text $modernLine -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    [void](Complete-PstTuiFrame)
                    $painted = $true
                }
                $idle = Read-PstTuiIdleKey -IdleMilliseconds 120
                if ($null -ne $idle) {
                    break
                }
            }
            Show-PstTuiMessage -Message 'Progress demo finished.' -Theme $Theme
        }
        'Spinner' {
            $styles = @('Classic', 'Circle', 'Braille')
            $ascii = $false
            if ($Theme.ContainsKey('UseAscii')) { $ascii = [bool]$Theme.UseAscii }
            $tick = 0
            $started = Get-Date
            $finished = $false
            $painted = $false
            while (-not $finished) {
                $elapsed = '{0:0.0}s' -f ((Get-Date) - $started).TotalSeconds
                $spinLines = New-Object 'System.Collections.Generic.List[string]'
                $spinTops = New-Object 'System.Collections.Generic.List[int]'
                $row = 5
                foreach ($style in $styles) {
                    $label = $style
                    if ($ascii -and $style -ne 'Classic') {
                        $label = $style + ' (ASCII fallback)'
                    }
                    $line = Format-PstTuiSpinnerLine -Index $tick -Style $style -Label ('Working...  ' + $label) -Elapsed $elapsed -Ascii:$ascii
                    [void]$spinLines.Add((Format-PstTuiPad -Text $line -Width $width))
                    [void]$spinTops.Add($row)
                    $row++
                }
                $updated = $false
                if ($painted) {
                    $updated = Update-PstTuiPreviousFrameRow -Top $spinTops.ToArray() -Text $spinLines.ToArray() -Theme $Theme -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -AnsiPrefix $Theme.AccentAnsi
                }
                if (-not $updated) {
                    Show-PstTuiFrameChrome -Theme $Theme -Title 'Spinner demo' -Breadcrumb 'In-place spinners' -StatusHint 'Any key stops the spinners'
                    Write-PstTuiAt -Left 2 -Top 3 -Text (Format-PstTuiPad -Text 'Each glyph rewrites the same line. This is not a progress bar.' -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    for ($s = 0; $s -lt $spinLines.Count; $s++) {
                        Write-PstTuiAt -Left 2 -Top $spinTops[$s] -Text $spinLines[$s] -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    }
                    [void](Complete-PstTuiFrame)
                    $painted = $true
                }
                $tick++
                $idle = Read-PstTuiIdleKey -IdleMilliseconds 90
                if ($null -ne $idle) {
                    $finished = $true
                }
            }
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Spinner demo' -Breadcrumb 'In-place spinners' -StatusHint 'Any key returns'
            $row = 5
            foreach ($style in $styles) {
                $label = $style
                if ($ascii -and $style -ne 'Classic') {
                    $label = $style + ' (ASCII fallback)'
                }
                $done = Format-PstTuiSpinnerLine -Index 0 -Style $style -Label ('Working...  ' + $label) -Done -Ascii:$ascii
                Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $done -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $row++
            }
            [void](Complete-PstTuiFrame)
            [void](Read-PstTuiKey)
        }
        'Table' {
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Table demo' -Breadcrumb 'Table' -StatusHint 'Any key returns'
            $rows = @(
                [PSCustomObject]@{ Name = 'Menu'; Style = $Theme.Style }
                [PSCustomObject]@{ Name = 'Progress'; Style = $Theme.ProgressStyle }
                [PSCustomObject]@{ Name = 'Spinner'; Style = $Theme.SpinnerStyle }
            )
            $lines = @(Format-PstTuiTable -Header @('Name', 'Style') -Row $rows -ColumnWidth @(16, 12) -Box $Theme.Box)
            $top = 3
            foreach ($line in $lines) {
                Write-PstTuiAt -Left 2 -Top $top -Text (Format-PstTuiPad -Text $line -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $top++
            }
            [void](Complete-PstTuiFrame)
            [void](Read-PstTuiKey)
        }
        'Input' {
            $null = Read-PstTuiText -Prompt 'Enter a function noun (letters only)' -Theme $Theme -Mandatory -Pattern '^[A-Za-z][A-Za-z0-9]*$'
        }
        'Confirm' {
            $ok = Show-PstTuiConfirm -Prompt 'Continue with the showcase?' -Theme $Theme
            $text = 'You chose No.'
            if ($ok) { $text = 'You chose Yes.' }
            Show-PstTuiMessage -Message $text -Theme $Theme
        }
        'Message' {
            Show-PstTuiMessage -Message "This is a message dialog.`nPress any key to return." -Theme $Theme
        }
        'StatusBar' {
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Status bar demo' -Breadcrumb 'StatusBar' -StatusHint 'Up/Down Move  Enter Select  C View code  Esc Back' -StatusMessage 'Hints stay on the last row'
            Write-PstTuiAt -Left 2 -Top 4 -Text (Format-PstTuiPad -Text 'The status bar always shows the keys for this screen.' -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
            [void](Complete-PstTuiFrame)
            [void](Read-PstTuiKey)
        }
        'Theme' {
            $useVt = Test-PstTuiVirtualTerminal
            $useTrueColor = $false
            if (Test-PstTuiPowerShell7) {
                $useTrueColor = Test-PstTuiTrueColor
            }
            $previewStyle = 'Terminal'
            if ($Theme.Style -eq 'Classic' -or $Theme.Style -eq 'Modern') {
                $previewStyle = $Theme.Style
            }
            $styleCycle = @('Terminal', 'Classic', 'Modern')
            $tick = 0
            $running = $true
            $themePainted = $false
            $themeSpinnerTop = -1
            $themePaintedStyle = ''
            while ($running) {
                $hostFg = [ConsoleColor]::Gray
                $hostBg = [ConsoleColor]::Black
                if ($Theme.ContainsKey('HostForeground')) { $hostFg = $Theme.HostForeground }
                if ($Theme.ContainsKey('HostBackground')) { $hostBg = $Theme.HostBackground }
                $forceAscii = $false
                if ($Theme.ContainsKey('UseAscii')) { $forceAscii = [bool]$Theme.UseAscii }
                $preview = Get-PstTuiTheme -Style $previewStyle -UseVirtualTerminal $useVt -UseTrueColor $useTrueColor -HostForeground $hostFg -HostBackground $hostBg -ForceAscii:$forceAscii
                $note = ''
                if ($previewStyle -eq 'Modern' -and $preview.Style -ne 'Modern') {
                    $note = 'Modern requested, fell back to Terminal (VT unavailable)'
                    $previewStyle = 'Terminal'
                }
                $size = Get-PstTuiWindowSize
                $width = $size.Width - 5
                if ($themePainted -and $themePaintedStyle -eq $preview.Style -and $themeSpinnerTop -ge 0) {
                    $previewAsciiTick = $false
                    if ($preview.ContainsKey('UseAscii')) { $previewAsciiTick = [bool]$preview.UseAscii }
                    $spinTick = Format-PstTuiSpinnerLine -Index $tick -Style $preview.SpinnerStyle -Label 'Working...' -Ascii:$previewAsciiTick
                    $spinLine = Format-PstTuiPad -Text ('Spinner   ' + $spinTick) -Width $width
                    if (Update-PstTuiPreviousFrameRow -Top @($themeSpinnerTop) -Text @($spinLine) -Theme $preview -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -AnsiPrefix $preview.TextAnsi) {
                        $tick++
                        $key = Read-PstTuiIdleKey -IdleMilliseconds 90
                        if ($null -ne $key) {
                            if ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Q) {
                                $running = $false
                            }
                            elseif ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                                $styleIndex = 0
                                for ($s = 0; $s -lt $styleCycle.Count; $s++) {
                                    if ($styleCycle[$s] -eq $previewStyle) { $styleIndex = $s }
                                }
                                $delta = 1
                                if ($key.Key -eq [ConsoleKey]::LeftArrow) { $delta = -1 }
                                $styleIndex = Move-PstTuiMenuIndex -Index $styleIndex -Count $styleCycle.Count -Delta $delta
                                $previewStyle = $styleCycle[$styleIndex]
                                $themePainted = $false
                                Reset-PstTuiFrameHistory
                            }
                        }
                        continue
                    }
                }
                Show-PstTuiFrameChrome -Theme $preview -Title 'Theme demo' -Breadcrumb ('Preview: ' + $preview.Style) -StatusHint 'Left/Right or Tab switch theme  Esc returns' -StatusMessage $note

                $row = 3
                Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text 'Swatches' -Width $width) -AnsiPrefix $preview.AccentAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                $row++
                Write-PstTuiAt -Left 2 -Top $row -Text ' Text ' -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 10 -Top $row -Text ' Accent ' -AnsiPrefix $preview.AccentAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 20 -Top $row -Text ' Select ' -AnsiPrefix ($preview.SelectFgAnsi + $preview.SelectBgAnsi) -ForegroundColor $preview.SelectForeground -BackgroundColor $preview.SelectBackground -UseVirtualTerminal $preview.UseVirtualTerminal -KeepBackground
                Write-PstTuiAt -Left 30 -Top $row -Text ' Warn ' -AnsiPrefix $preview.WarningAnsi -ForegroundColor $preview.WarningForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 38 -Top $row -Text ' Error ' -AnsiPrefix $preview.ErrorAnsi -ForegroundColor $preview.ErrorForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                $row += 2

                $boxHeight = 3
                if (($row + 8) -gt ($size.Height - 3)) {
                    $boxHeight = 3
                }
                $boxLines = @(Format-PstTuiBox -Width ([Math]::Min(28, $width)) -Height $boxHeight -Title 'Border' -Box $preview.Box)
                foreach ($boxLine in $boxLines) {
                    if ($row -ge ($size.Height - 3)) { break }
                    Write-PstTuiAt -Left 2 -Top $row -Text $boxLine -AnsiPrefix $preview.TitleAnsi -ForegroundColor $preview.TitleForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                    $row++
                }
                $row++

                if ($row -lt ($size.Height - 3)) {
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text '> Selected row' -Width ([Math]::Min(24, $width))) -AnsiPrefix ($preview.SelectFgAnsi + $preview.SelectBgAnsi) -ForegroundColor $preview.SelectForeground -BackgroundColor $preview.SelectBackground -UseVirtualTerminal $preview.UseVirtualTerminal -KeepBackground
                    $row++
                }
                if ($row -lt ($size.Height - 3)) {
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text '  Unselected row' -Width ([Math]::Min(24, $width))) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                    $row++
                }
                $row++

                $ascii = ($preview.ProgressStyle -eq 'Classic')
                if ($preview.ContainsKey('UseAscii') -and $preview.UseAscii) { $ascii = $true }
                $bar = Format-PstTuiProgressBar -Percent 50 -Width 20 -Style $preview.ProgressStyle -Ascii:$ascii
                if ($row -lt ($size.Height - 3)) {
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text ('Progress  ' + $bar) -Width $width) -AnsiPrefix $preview.BarAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                    $row++
                }

                $previewAscii = $false
                if ($preview.ContainsKey('UseAscii')) { $previewAscii = [bool]$preview.UseAscii }
                $spin = Format-PstTuiSpinnerLine -Index $tick -Style $preview.SpinnerStyle -Label 'Working...' -Ascii:$previewAscii
                if ($row -lt ($size.Height - 3)) {
                    $themeSpinnerTop = $row
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text ('Spinner   ' + $spin) -Width $width) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                    $row++
                }

                $caps = 'VT: {0}   Truecolour: {1}   Style: {2}' -f $useVt, $useTrueColor, $preview.Style
                if ($row -lt ($size.Height - 3)) {
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $caps -Width $width) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                }

                [void](Complete-PstTuiFrame)
                $themePainted = $true
                $themePaintedStyle = [string]$preview.Style
                $tick++
                $key = Read-PstTuiIdleKey -IdleMilliseconds 90
                if ($null -ne $key) {
                    if ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Q) {
                        $running = $false
                    }
                    elseif ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                        $styleIndex = 0
                        for ($s = 0; $s -lt $styleCycle.Count; $s++) {
                            if ($styleCycle[$s] -eq $previewStyle) { $styleIndex = $s }
                        }
                        $delta = 1
                        if ($key.Key -eq [ConsoleKey]::LeftArrow) { $delta = -1 }
                        $styleIndex = Move-PstTuiMenuIndex -Index $styleIndex -Count $styleCycle.Count -Delta $delta
                        $previewStyle = $styleCycle[$styleIndex]
                        $themePainted = $false
                        Reset-PstTuiFrameHistory
                    }
                }
            }
        }
        default {
            Show-PstTuiMessage -Message ("Unknown demo: {0}" -f $Name) -Theme $Theme
        }
    }
}

function Show-PstTuiShowcaseCode {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [string]$Name,

        [Parameter(Mandatory = $true)]
        [hashtable]$Theme
    )

    $snippetStyle = 'Classic'
    if ($Theme.Style -eq 'Modern') {
        $snippetStyle = 'Modern'
    }
    $snippet = Get-PstTuiShowcaseSnippet -Name $Name -Style $snippetStyle
    Show-PstTuiFrameChrome -Theme $Theme -Title 'View code' -Breadcrumb $Name -StatusHint 'Any key returns'
    $size = Get-PstTuiWindowSize
    $width = $size.Width - 5
    $row = 3
    foreach ($line in @($snippet -split '\r?\n')) {
        Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $line -Width $width) -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
        $row++
        if ($row -ge ($size.Height - 3)) { break }
    }
    [void](Complete-PstTuiFrame)
    [void](Read-PstTuiKey)
}

function Invoke-PstTuiShowcase {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [string]$Demo,

        [Parameter(Mandatory = $false)]
        [switch]$Ascii
    )

    $saved = $null
    $catalog = @(Get-PstTuiShowcaseCatalog)
    $names = @($catalog.Name)

    try {
        $saved = Enter-PstTuiSession -Theme $Theme
        $hostFg = [ConsoleColor]::Gray
        $hostBg = [ConsoleColor]::Black
        $useVt = Test-PstTuiVirtualTerminal
        $useTrueColor = $false
        if ($Theme.ContainsKey('HostForeground')) { $hostFg = $Theme.HostForeground }
        if ($Theme.ContainsKey('HostBackground')) { $hostBg = $Theme.HostBackground }
        if ($Theme.ContainsKey('UseVirtualTerminal')) { $useVt = [bool]$Theme.UseVirtualTerminal }
        if ($Theme.ContainsKey('UseTrueColor')) { $useTrueColor = [bool]$Theme.UseTrueColor }
        $Theme = Get-PstTuiTheme -Style $Theme.Style -UseVirtualTerminal $useVt -UseTrueColor $useTrueColor -HostForeground $hostFg -HostBackground $hostBg -ForceAscii:$Ascii

        if (-not [string]::IsNullOrWhiteSpace($Demo)) {
            Show-PstTuiShowcaseDemo -Name $Demo -Theme $Theme
            Show-PstTuiShowcaseCode -Name $Demo -Theme $Theme
            return
        }

        $index = 0
        $running = $true
        $painted = $false
        $previousIndex = $index
        $labels = New-Object 'System.Collections.Generic.List[string]'
        foreach ($item in $catalog) {
            [void]$labels.Add(('{0,-12} {1}' -f $item.Name, $item.Description))
        }
        $labelArray = [string[]]$labels.ToArray()

        while ($running) {
            if ($script:PstTuiSessionState -and $script:PstTuiSessionState.CancelRequested) {
                break
            }

            $size = Get-PstTuiWindowSize
            $width = $size.Width - 5
            $lines = @(Format-PstTuiMenu -Item $labelArray -SelectedIndex $index -Width $width)
            $moved = $false
            if ($painted -and $previousIndex -ne $index) {
                $moved = Update-PstTuiMenuSelectionRow -Line $lines -PreviousIndex $previousIndex -SelectedIndex $index -Top 3 -Theme $Theme
            }
            if (-not $moved) {
                Show-PstTuiFrameChrome -Theme $Theme -Title 'MyPowerShellTemplates TUI Showcase' -Breadcrumb ('Style: ' + $Theme.Style) -StatusHint 'Up/Down Move  Enter Open  C View code  Esc Quit'
                Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 3 -Theme $Theme
                [void](Complete-PstTuiFrame)
            }
            $painted = $true
            $previousIndex = $index

            $pending = $true
            while ($pending -and $running) {
                $key = Read-PstTuiKey
                if ($key.Key -eq [ConsoleKey]::C -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
                    $running = $false
                    break
                }
                if ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Q) {
                    $running = $false
                }
                elseif ($key.Key -eq [ConsoleKey]::UpArrow) {
                    $index = Move-PstTuiMenuIndex -Index $index -Count $names.Count -Delta -1
                }
                elseif ($key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                    $index = Move-PstTuiMenuIndex -Index $index -Count $names.Count -Delta 1
                }
                elseif ($key.Key -eq [ConsoleKey]::C) {
                    Show-PstTuiShowcaseCode -Name $names[$index] -Theme $Theme
                    $painted = $false
                    Reset-PstTuiFrameHistory
                }
                elseif ($key.Key -eq [ConsoleKey]::Enter) {
                    Show-PstTuiShowcaseDemo -Name $names[$index] -Theme $Theme
                    $painted = $false
                    Reset-PstTuiFrameHistory
                }

                $pending = $false
                try {
                    if ($running -and [Console]::KeyAvailable -and ($key.Key -eq [ConsoleKey]::UpArrow -or $key.Key -eq [ConsoleKey]::DownArrow -or $key.Key -eq [ConsoleKey]::Tab)) {
                        $pending = $true
                    }
                }
                catch {
                    $pending = $false
                }
            }
        }
    }
    catch {
        if ($saved) {
            Restore-PstTuiConsoleState -SavedState $saved
        }
        throw
    }
    finally {
        if ($saved) {
            Exit-PstTuiSession -SavedState $saved
        }
    }
}
