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
            for ($tick = 0; $tick -lt 16; $tick++) {
                Show-PstTuiBusy -Message 'Working' -Percent ([Math]::Min(100, $tick * 7)) -Tick $tick -Theme $Theme
                Start-Sleep -Milliseconds 80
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
            Show-PstTuiMessage -Message 'Spinner demo finished.' -Theme $Theme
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
            Show-PstTuiFrameChrome -Theme $Theme -Title 'Theme demo' -Breadcrumb ('Resolved style: ' + $Theme.Style) -StatusHint 'Any key returns'
            $info = @(
                ('Style: ' + $Theme.Style),
                ('Virtual terminal: ' + $Theme.UseVirtualTerminal),
                ('True colour: ' + $Theme.UseTrueColor),
                ('Progress: ' + $Theme.ProgressStyle),
                ('Spinner: ' + $Theme.SpinnerStyle),
                ('Box corner: ' + $Theme.Box.TopLeft)
            )
            $row = 3
            foreach ($line in $info) {
                Write-PstTuiAt -Left 2 -Top $row -Text (Format-PstTuiPad -Text $line -Width $width) -AnsiPrefix $Theme.TextAnsi -ForegroundColor $Theme.TextForeground -BackgroundColor $Theme.Background -UseVirtualTerminal $Theme.UseVirtualTerminal
                $row++
            }
            [void](Read-PstTuiKey)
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
