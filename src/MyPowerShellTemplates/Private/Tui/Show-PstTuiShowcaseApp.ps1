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
            for ($percent = 0; $percent -le 100; $percent += 10) {
                Show-PstTuiFrameChrome -Theme $Theme -Title 'Progress demo' -Breadcrumb ('Style: ' + $Theme.ProgressStyle) -StatusHint 'Any key skips  |  wait for the bar'
                $ascii = ($Theme.ProgressStyle -eq 'Classic')
                $bar = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style $Theme.ProgressStyle -Ascii:$ascii
                Write-PstTuiAt -Left 2 -Top 4 -Text (Format-PstTuiPad -Text $bar -Width $width) -AnsiPrefix $Theme.BarAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $classic = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style Classic
                $modern = Format-PstTuiProgressBar -Percent $percent -Width 24 -Style Modern -Ascii:($Theme.Style -eq 'Classic')
                Write-PstTuiAt -Left 2 -Top 6 -Text (Format-PstTuiPad -Text ('Classic: ' + $classic) -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                Write-PstTuiAt -Left 2 -Top 7 -Text (Format-PstTuiPad -Text ('Modern:  ' + $modern) -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                Start-Sleep -Milliseconds 120
                try {
                    if ([Console]::KeyAvailable) {
                        [void][Console]::ReadKey($true)
                        break
                    }
                }
                catch {
                    break
                }
            }
            Show-PstTuiMessage -Message 'Progress demo finished.' -Theme $Theme
        }
        'Spinner' {
            $styles = @('Classic', 'Circle', 'Braille')
            $tick = 0
            $started = Get-Date
            $finished = $false
            while (-not $finished) {
                $elapsed = '{0:0.0}s' -f ((Get-Date) - $started).TotalSeconds
                Show-PstTuiFrameChrome -Theme $Theme -Title 'Spinner demo' -Breadcrumb 'In-place spinners' -StatusHint 'Any key stops the spinners'
                Write-PstTuiAt -Left 2 -Top 3 -Text (Format-PstTuiPad -Text 'Each glyph rewrites the same line. This is not a progress bar.' -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $row = 5
                foreach ($style in $styles) {
                    $line = Format-PstTuiSpinnerLine -Index $tick -Style $style -Label ('Working...  ' + $style) -Elapsed $elapsed
                    Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $line -Width $width) -AnsiPrefix $Theme.AccentAnsi -ForegroundColor $Theme.AccentForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                    $row++
                }
                Start-Sleep -Milliseconds 90
                $tick++
                try {
                    if ([Console]::KeyAvailable) {
                        [void][Console]::ReadKey($true)
                        $finished = $true
                    }
                }
                catch {
                    $finished = $true
                }
            }
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Spinner demo' -Breadcrumb 'In-place spinners' -StatusHint 'Any key returns'
            $row = 5
            foreach ($style in $styles) {
                $done = Format-PstTuiSpinnerLine -Index 0 -Style $style -Label ('Working...  ' + $style) -Done
                Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $done -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $row++
            }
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
            [void](Read-PstTuiKey)
        }
        'Theme' {
            $useVt = $false
            $useTrueColor = $false
            if (Test-PstTuiPowerShell7) {
                $useVt = Test-PstTuiVirtualTerminal
                $useTrueColor = Test-PstTuiTrueColor
            }
            $previewStyle = 'Classic'
            if ($Theme.Style -eq 'Modern') {
                $previewStyle = 'Modern'
            }
            $tick = 0
            $running = $true
            while ($running) {
                $preview = Get-PstTuiTheme -Style $previewStyle -UseVirtualTerminal $useVt -UseTrueColor $useTrueColor
                $note = ''
                if ($previewStyle -eq 'Modern' -and $preview.Style -ne 'Modern') {
                    $note = 'Modern requested, fell back to Classic (VT unavailable)'
                    $previewStyle = 'Classic'
                }
                Show-PstTuiFrameChrome -Theme $preview -Title 'Theme demo' -Breadcrumb ('Preview: ' + $preview.Style) -StatusHint 'Left/Right or Tab switch theme  Esc returns' -StatusMessage $note

                Write-PstTuiAt -Left 2 -Top 3 -Text (Format-PstTuiPad -Text 'Swatches' -Width $width) -AnsiPrefix $preview.AccentAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 2 -Top 4 -Text (Format-PstTuiPad -Text ' Text ' -Width 10) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 13 -Top 4 -Text (Format-PstTuiPad -Text ' Accent ' -Width 10) -AnsiPrefix $preview.AccentAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 24 -Top 4 -Text (Format-PstTuiPad -Text ' Select ' -Width 10) -AnsiPrefix ($preview.SelectFgAnsi + $preview.SelectBgAnsi) -ForegroundColor $preview.SelectForeground -BackgroundColor $preview.SelectBackground -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 35 -Top 4 -Text (Format-PstTuiPad -Text ' Warn ' -Width 8) -AnsiPrefix $preview.WarningAnsi -ForegroundColor $preview.WarningForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 44 -Top 4 -Text (Format-PstTuiPad -Text ' Error ' -Width 8) -AnsiPrefix $preview.ErrorAnsi -ForegroundColor $preview.ErrorForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal

                $boxLines = @(Format-PstTuiBox -Width 28 -Height 3 -Title 'Border' -Box $preview.Box)
                $boxRow = 6
                foreach ($boxLine in $boxLines) {
                    Write-PstTuiAt -Left 2 -Top $boxRow -Text $boxLine -AnsiPrefix $preview.TitleAnsi -ForegroundColor $preview.TitleForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal
                    $boxRow++
                }

                Write-PstTuiAt -Left 2 -Top 10 -Text (Format-PstTuiPad -Text '> Selected row' -Width 24) -AnsiPrefix ($preview.SelectFgAnsi + $preview.SelectBgAnsi) -ForegroundColor $preview.SelectForeground -BackgroundColor $preview.SelectBackground -UseVirtualTerminal $preview.UseVirtualTerminal
                Write-PstTuiAt -Left 2 -Top 11 -Text (Format-PstTuiPad -Text '  Unselected row' -Width 24) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal

                $ascii = ($preview.ProgressStyle -eq 'Classic')
                $bar = Format-PstTuiProgressBar -Percent 50 -Width 20 -Style $preview.ProgressStyle -Ascii:$ascii
                Write-PstTuiAt -Left 2 -Top 13 -Text (Format-PstTuiPad -Text ('Progress  ' + $bar) -Width $width) -AnsiPrefix $preview.BarAnsi -ForegroundColor $preview.AccentForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal

                $spin = Format-PstTuiSpinnerLine -Index $tick -Style $preview.SpinnerStyle -Label 'Working...'
                Write-PstTuiAt -Left 2 -Top 14 -Text (Format-PstTuiPad -Text ('Spinner   ' + $spin) -Width $width) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal

                $caps = 'VT: {0}   Truecolour: {1}   Style: {2}' -f $useVt, $useTrueColor, $preview.Style
                Write-PstTuiAt -Left 2 -Top 16 -Text (Format-PstTuiPad -Text $caps -Width $width) -AnsiPrefix $preview.TextAnsi -ForegroundColor $preview.TextForeground -BackgroundColor $preview.Background -UseVirtualTerminal $preview.UseVirtualTerminal

                Start-Sleep -Milliseconds 90
                $tick++
                try {
                    if ([Console]::KeyAvailable) {
                        $key = [Console]::ReadKey($true)
                        if ($key.Key -eq [ConsoleKey]::Escape -or $key.Key -eq [ConsoleKey]::Enter -or $key.Key -eq [ConsoleKey]::Q) {
                            $running = $false
                        }
                        elseif ($key.Key -eq [ConsoleKey]::LeftArrow -or $key.Key -eq [ConsoleKey]::RightArrow -or $key.Key -eq [ConsoleKey]::Tab) {
                            if ($previewStyle -eq 'Classic') {
                                $previewStyle = 'Modern'
                            }
                            else {
                                $previewStyle = 'Classic'
                            }
                        }
                    }
                }
                catch {
                    $running = $false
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
    [void](Read-PstTuiKey)
}

function Invoke-PstTuiShowcase {
    [CmdletBinding()]
    param (
        [Parameter(Mandatory = $true)]
        [hashtable]$Theme,

        [Parameter(Mandatory = $false)]
        [string]$Demo
    )

    $saved = $null
    $catalog = @(Get-PstTuiShowcaseCatalog)
    $names = @($catalog.Name)

    try {
        $saved = Enter-PstTuiSession -Theme $Theme

        if (-not [string]::IsNullOrWhiteSpace($Demo)) {
            Show-PstTuiShowcaseDemo -Name $Demo -Theme $Theme
            Show-PstTuiShowcaseCode -Name $Demo -Theme $Theme
            return
        }

        $index = 0
        $running = $true
        while ($running) {
            if ($script:PstTuiSessionState -and $script:PstTuiSessionState.CancelRequested) {
                break
            }

            $size = Get-PstTuiWindowSize
            $width = $size.Width - 5
            Show-PstTuiFrameChrome -Theme $Theme -Title 'MyPowerShellTemplates TUI Showcase' -Breadcrumb ('Style: ' + $Theme.Style) -StatusHint 'Up/Down Move  Enter Open  C View code  Esc Quit'
            $labels = @()
            foreach ($item in $catalog) {
                $labels += ('{0,-12} {1}' -f $item.Name, $item.Description)
            }
            $lines = @(Format-PstTuiMenu -Item $labels -SelectedIndex $index -Width $width)
            Write-PstTuiMenuLine -Line $lines -SelectedIndex $index -Top 3 -Theme $Theme

            $key = Read-PstTuiKey
            if ($key.Key -eq [ConsoleKey]::C -and ($key.Modifiers -band [ConsoleModifiers]::Control)) {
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
            }
            elseif ($key.Key -eq [ConsoleKey]::Enter) {
                Show-PstTuiShowcaseDemo -Name $names[$index] -Theme $Theme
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
