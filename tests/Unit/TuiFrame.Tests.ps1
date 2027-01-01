$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates'
Import-Module $script:ModulePath -Force

InModuleScope 'MyPowerShellTemplates' {

    Describe 'TUI frame buffer diff' -Tag 'Unit' {
        It 'Should produce no writes when the frame is unchanged' {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
            $frame = New-PstTuiFrame -Width 20 -Height 6 -Theme $theme
            Set-PstTuiFrameText -Frame $frame -Left 1 -Top 1 -Text 'Hello' -ForegroundColor White
            $runs = @(Compare-PstTuiFrame -Previous $frame -Current $frame)
            $runs.Count | Should -Be 0
        }

        It 'Should emit a minimal write when one cell changes' {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
            $before = New-PstTuiFrame -Width 20 -Height 6 -Theme $theme
            Set-PstTuiFrameText -Frame $before -Left 2 -Top 2 -Text '|  Working...' -ForegroundColor Yellow

            $after = New-PstTuiFrame -Width 20 -Height 6 -Theme $theme
            Set-PstTuiFrameText -Frame $after -Left 2 -Top 2 -Text '/  Working...' -ForegroundColor Yellow

            $runs = @(Compare-PstTuiFrame -Previous $before -Current $after)
            $runs.Count | Should -BeGreaterThan 0
            @($runs | Select-Object -ExpandProperty Top -Unique).Count | Should -Be 1
            $runs[0].Top | Should -Be 2
            (($runs | ForEach-Object { $_.Text }) -join '') | Should -Match '/'
        }

        It 'Should request a full redraw after a resize' {
            $theme = Get-PstTuiTheme -Style Classic -UseVirtualTerminal $false
            $small = New-PstTuiFrame -Width 20 -Height 6 -Theme $theme
            $large = New-PstTuiFrame -Width 30 -Height 8 -Theme $theme
            $runs = @(Compare-PstTuiFrame -Previous $small -Current $large)
            $runs.Count | Should -BeGreaterThan 0
            ($runs | Measure-Object).Count | Should -BeGreaterThan 6
        }

        It 'Should record writes through a fake console writer' {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            $frame = New-PstTuiFrame -Width 12 -Height 4 -Theme $theme
            Set-PstTuiFrameText -Frame $frame -Left 0 -Top 0 -Text 'Hi' -ForegroundColor Cyan
            $runs = @(Compare-PstTuiFrame -Previous $null -Current $frame)
            Write-PstTuiFrameRun -Run $runs -Theme $theme -FullRedraw
            $script:PstTuiFrameWriteLog.Count | Should -BeGreaterThan 0

            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            $same = @(Compare-PstTuiFrame -Previous $frame -Current $frame)
            Write-PstTuiFrameRun -Run $same -Theme $theme
            @($script:PstTuiFrameWriteLog | Where-Object { $_.Kind -eq 'None' }).Count | Should -Be 1
            $script:PstTuiFrameWriteLog = $null
        }
    }

    Describe 'TUI Terminal theme' -Tag 'Unit' {
        It 'Should resolve Auto to Terminal' {
            Resolve-PstTuiStyle -Style Auto -UseVirtualTerminal $false | Should -Be 'Terminal'
            Resolve-PstTuiStyle -Style Auto -UseVirtualTerminal $true | Should -Be 'Terminal'
        }

        It 'Should preserve the host background and emit no background colour codes' {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $true -UseTrueColor $false
            $theme.Style | Should -Be 'Terminal'
            $theme.PreserveBackground | Should -BeTrue

            $frame = New-PstTuiFrame -Width 16 -Height 4 -Theme $theme
            Set-PstTuiFrameText -Frame $frame -Left 1 -Top 1 -Text 'Ready' -ForegroundColor Cyan -AnsiPrefix $theme.TextAnsi
            $cell = Get-PstTuiFrameCell -Frame $frame -Left 1 -Top 1
            $cell.Bg | Should -BeNullOrEmpty

            if ($theme.UseVirtualTerminal) {
                $theme.SelectFgAnsi | Should -Match '\[7m'
                $esc = [char]27
                $payload = '{0}[49m{1}Ready' -f $esc, $theme.TextAnsi
                $payload | Should -Match '\[49m'
                $payload | Should -Not -Match '\[44m'
                $payload | Should -Not -Match '48;2;'
            }
            else {
                $theme.TextAnsi | Should -BeNullOrEmpty
                $theme.SelectForeground | Should -Not -Be $theme.SelectBackground
            }
        }

        It 'Should keep Classic as a solid background theme' {
            $theme = Get-PstTuiTheme -Style Classic -UseVirtualTerminal $false
            $theme.Style | Should -Be 'Classic'
            $theme.PreserveBackground | Should -BeFalse
            $theme.Background | Should -Be ([ConsoleColor]::DarkBlue)
        }
    }

    Describe 'TUI showcase demo frames' -Tag 'Unit' {
        BeforeAll {
            $script:DemoTheme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
        }

        It 'Should render menu rows' {
            $text = Format-PstTuiShowcaseDemoFrame -Name Menu -Theme $script:DemoTheme
            $text | Should -Match 'Build module'
            $text | Should -Match 'Run tests'
        }

        It 'Should render a progress bar' {
            $text = Format-PstTuiShowcaseDemoFrame -Name Progress -Theme $script:DemoTheme
            $text | Should -Match '50%'
            $text | Should -Match '\['
        }

        It 'Should render Classic, Circle, and Braille spinner frames' {
            $text = Format-PstTuiShowcaseDemoFrame -Name Spinner -Theme $script:DemoTheme -Tick 0
            $text | Should -Match 'Working\.\.\.  Classic'
            $text | Should -Match 'Working\.\.\.  Circle'
            $text | Should -Match 'Working\.\.\.  Braille'
            if ($script:DemoTheme.UseAscii) {
                $text | Should -Match 'ASCII fallback'
            }
            $text | Should -Match '\|'
        }

        It 'Should render every Theme demo section' {
            $text = Format-PstTuiShowcaseDemoFrame -Name Theme -Theme $script:DemoTheme
            $text | Should -Match 'Swatches'
            $text | Should -Match 'Border'
            $text | Should -Match 'Selected row'
            $text | Should -Match 'Unselected row'
            $text | Should -Match 'Progress'
            $text | Should -Match 'Spinner'
            $text | Should -Match 'Style:'
        }
    }

    Describe 'TUI selected-row contrast' -Tag 'Unit' {
        It 'Should never paint a selected row with identical foreground and background' {
            foreach ($style in @('Terminal', 'Classic', 'Modern')) {
                foreach ($useVt in @($false, $true)) {
                    $theme = Get-PstTuiTheme -Style $style -UseVirtualTerminal $useVt -UseTrueColor $false -HostForeground Gray -HostBackground Black
                    $theme.SelectForeground | Should -Not -Be $theme.SelectBackground
                    if ($theme.Style -eq 'Terminal' -and -not $theme.UseVirtualTerminal) {
                        $theme.SelectForeground | Should -Be ([ConsoleColor]::Black)
                        $theme.SelectBackground | Should -Be ([ConsoleColor]::Gray)
                    }
                }
            }
        }

        It 'Should keep Terminal selected-row text visible, including the item label' {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false -HostForeground Gray -HostBackground Black
            $frame = New-PstTuiFrame -Width 40 -Height 8 -Theme $theme
            $lines = @(Format-PstTuiMenu -Item @('Menu', 'Progress', 'Spinner') -SelectedIndex 1 -Width 30)
            Set-PstTuiFrameText -Frame $frame -Left 2 -Top 3 -Text $lines[1] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground
            $rendered = Get-PstTuiFrameLine -Frame $frame -Top 3
            $rendered | Should -Not -BeNullOrEmpty
            $rendered.Trim() | Should -Not -Be ''
            $rendered | Should -Match 'Progress'
            $rendered | Should -Match '>'
            $cell = Get-PstTuiFrameCell -Frame $frame -Left 2 -Top 3
            $cell.Fg | Should -Not -Be $cell.Bg
            $cell.Bg | Should -Be $theme.SelectBackground
        }

        It 'Should swap a light host pair so Terminal selection stays readable' {
            $pair = Get-PstTuiContrastPair -HostForeground Black -HostBackground White
            $pair.Foreground | Should -Be ([ConsoleColor]::White)
            $pair.Background | Should -Be ([ConsoleColor]::Black)
            $same = Get-PstTuiContrastPair -HostForeground Gray -HostBackground Gray
            $same.Foreground | Should -Not -Be $same.Background
        }
    }

    Describe 'TUI menu move performance' -Tag 'Unit' {
        It 'Should redraw only the changed menu rows' {
            $theme = Get-PstTuiTheme -Style Classic -UseVirtualTerminal $false
            $before = New-PstTuiFrame -Width 80 -Height 30 -Theme $theme
            $after = Copy-PstTuiFrame -Frame $before
            $oldLines = @(Format-PstTuiMenu -Item @('Menu', 'Progress', 'Spinner') -SelectedIndex 0 -Width 40)
            $newLines = @(Format-PstTuiMenu -Item @('Menu', 'Progress', 'Spinner') -SelectedIndex 1 -Width 40)
            Set-PstTuiFrameText -Frame $before -Left 2 -Top 3 -Text $oldLines[0] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground
            Set-PstTuiFrameText -Frame $before -Left 2 -Top 4 -Text $oldLines[1] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
            Set-PstTuiFrameText -Frame $after -Left 2 -Top 3 -Text $newLines[0] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
            Set-PstTuiFrameText -Frame $after -Left 2 -Top 4 -Text $newLines[1] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground

            $runs = @(Compare-PstTuiFrame -Previous $before -Current $after)
            $tops = @($runs | Select-Object -ExpandProperty Top -Unique)
            $tops.Count | Should -Be 2
            $tops | Should -Contain 3
            $tops | Should -Contain 4
        }

        It 'Should flush the new highlight and clear the old one after a <Style> menu move' -ForEach @(
            @{ Style = 'Terminal' }
            @{ Style = 'Classic' }
        ) {
            $theme = Get-PstTuiTheme -Style $Style -UseVirtualTerminal $false
            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            Reset-PstTuiFrameHistory

            $items = @('Menu', 'SubMenu', 'Checkbox', 'Message')
            $script:PstTuiActiveFrame = New-PstTuiFrame -Width 79 -Height 24 -Theme $theme
            $firstLines = @(Format-PstTuiMenu -Item $items -SelectedIndex 0 -Width 74)
            for ($i = 0; $i -lt $firstLines.Count; $i++) {
                if ($i -eq 0) {
                    Set-PstTuiFrameText -Frame $script:PstTuiActiveFrame -Left 2 -Top (3 + $i) -Text $firstLines[$i] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground
                }
                else {
                    Set-PstTuiFrameText -Frame $script:PstTuiActiveFrame -Left 2 -Top (3 + $i) -Text $firstLines[$i] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
                }
            }
            [void](Complete-PstTuiFrame)

            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            $movedLines = @(Format-PstTuiMenu -Item $items -SelectedIndex 1 -Width 74)
            $moved = Update-PstTuiMenuSelectionRow -Line $movedLines -PreviousIndex 0 -SelectedIndex 1 -Top 3 -Theme $theme
            $moved | Should -BeTrue

            $flushed = @($script:PstTuiFrameWriteLog | Where-Object { $_.PSObject.Properties.Name -contains 'Top' })
            $flushed.Count | Should -BeGreaterThan 0
            $oldRow = (($flushed | Where-Object { $_.Top -eq 3 } | ForEach-Object { $_.Text }) -join '')
            $newRow = (($flushed | Where-Object { $_.Top -eq 4 } | ForEach-Object { $_.Text }) -join '')
            $oldRow | Should -Match 'Menu'
            $oldRow | Should -Not -Match '>'
            $newRow | Should -Match '>'
            $newRow | Should -Match 'SubMenu'

            $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
            $updated = Update-PstTuiPreviousFrameRow -Top @(6) -Text @(' /  Working...') -Theme $theme -ForegroundColor $theme.AccentForeground -BackgroundColor $theme.Background
            $updated | Should -BeTrue
            $partial = @($script:PstTuiFrameWriteLog | Where-Object { $_.PSObject.Properties.Name -contains 'Top' })
            $partial.Count | Should -BeGreaterThan 0
            (($partial | ForEach-Object { $_.Text }) -join '') | Should -Match 'Working'
            @($partial | Select-Object -ExpandProperty Top -Unique) | Should -Contain 6

            $script:PstTuiFrameWriteLog = $null
            Reset-PstTuiFrameHistory
        }

        # The self-hosted runner is slower and shared. CI sets PST_SKIP_PERF_TESTS only there.
        It 'Should render and diff an 80x30 menu move under 50 ms on average' -Skip:($env:PST_SKIP_PERF_TESTS -eq 'true') {
            $theme = Get-PstTuiTheme -Style Terminal -UseVirtualTerminal $false
            $samples = New-Object 'System.Collections.Generic.List[double]'
            $before = New-PstTuiFrame -Width 80 -Height 30 -Theme $theme
            $oldLines = @(Format-PstTuiMenu -Item @('Menu', 'SubMenu', 'Checkbox', 'Radio', 'Progress') -SelectedIndex 0 -Width 70)
            Set-PstTuiFrameText -Frame $before -Left 2 -Top 3 -Text $oldLines[0] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground
            Set-PstTuiFrameText -Frame $before -Left 2 -Top 4 -Text $oldLines[1] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
            for ($n = 0; $n -lt 8; $n++) {
                $after = Copy-PstTuiFrame -Frame $before
                $watch = [System.Diagnostics.Stopwatch]::StartNew()
                $newLines = @(Format-PstTuiMenu -Item @('Menu', 'SubMenu', 'Checkbox', 'Radio', 'Progress') -SelectedIndex 1 -Width 70)
                Set-PstTuiFrameText -Frame $after -Left 2 -Top 3 -Text $newLines[0] -ForegroundColor $theme.TextForeground -BackgroundColor $theme.Background
                Set-PstTuiFrameText -Frame $after -Left 2 -Top 4 -Text $newLines[1] -ForegroundColor $theme.SelectForeground -BackgroundColor $theme.SelectBackground -KeepBackground
                $runs = @(Compare-PstTuiFrame -Previous $before -Current $after -Row @(3, 4))
                $script:PstTuiFrameWriteLog = New-Object System.Collections.ArrayList
                Write-PstTuiFrameRun -Run $runs -Theme $theme
                $watch.Stop()
                [void]$samples.Add($watch.Elapsed.TotalMilliseconds)
                $script:PstTuiFrameWriteLog = $null
            }
            $average = ($samples | Measure-Object -Average).Average
            $average | Should -BeLessThan 50
        }
    }

    Describe 'TUI output encoding' -Tag 'Unit' {
        It 'Should save and restore console output encoding' {
            $original = [Console]::OutputEncoding
            $saved = Save-PstTuiConsoleState
            $saved.OutputEncoding | Should -Not -BeNullOrEmpty
            $saved.OutputEncoding.CodePage | Should -Be $original.CodePage

            $switched = Enable-PstTuiUtf8Output
            if ($switched) {
                [Console]::OutputEncoding.CodePage | Should -Be 65001
            }

            $script:PstTuiConsoleWriteLog = New-Object System.Collections.ArrayList
            Restore-PstTuiConsoleState -SavedState $saved
            $exit = $script:PstTuiConsoleWriteLog[0]
            $exit.OutputEncoding.CodePage | Should -Be $original.CodePage
            $script:PstTuiConsoleWriteLog = $null

            Restore-PstTuiConsoleState -SavedState $saved
            [Console]::OutputEncoding.CodePage | Should -Be $original.CodePage
        }
    }

    Describe 'TUI exit cleanup' -Tag 'Unit' {
        It 'Should reset colours, leave the alternate buffer, and restore saved console state' {
            $script:PstTuiConsoleWriteLog = New-Object System.Collections.ArrayList
            $saved = @{
                ForegroundColor         = [ConsoleColor]::Gray
                BackgroundColor         = [ConsoleColor]::Black
                CursorVisible           = $true
                CursorLeft              = 0
                CursorTop               = 0
                TreatControlCAsInput    = $false
                UsedAlternateBuffer     = $true
                UsedVirtualTerminal     = $true
                UsedSynchronizedOutput  = $true
                PaintedSolidBackground  = $false
            }
            Restore-PstTuiConsoleState -SavedState $saved
            $script:PstTuiConsoleWriteLog.Count | Should -Be 1
            $exit = $script:PstTuiConsoleWriteLog[0]
            $esc = [string][char]27
            $exit.Sequence | Should -Match ([regex]::Escape($esc + '[0m'))
            $exit.Sequence | Should -Match ([regex]::Escape($esc + '[?1049l'))
            $exit.Sequence | Should -Match ([regex]::Escape($esc + '[?2026l'))
            $exit.Sequence | Should -Match ([regex]::Escape($esc + '[?25h'))
            $exit.ForegroundColor | Should -Be ([ConsoleColor]::Gray)
            $exit.BackgroundColor | Should -Be ([ConsoleColor]::Black)
            $exit.CursorVisible | Should -BeTrue
            $script:PstTuiConsoleWriteLog = $null
        }

        It 'Should clear a Classic painted screen with the original background on non-VT hosts' {
            $script:PstTuiConsoleWriteLog = New-Object System.Collections.ArrayList
            $saved = @{
                ForegroundColor         = [ConsoleColor]::Gray
                BackgroundColor         = [ConsoleColor]::Black
                CursorVisible           = $true
                TreatControlCAsInput    = $false
                UsedAlternateBuffer     = $false
                UsedVirtualTerminal     = $false
                PaintedSolidBackground  = $true
            }
            Restore-PstTuiConsoleState -SavedState $saved
            $exit = $script:PstTuiConsoleWriteLog[0]
            $exit.Cleared | Should -BeTrue
            $exit.BackgroundColor | Should -Be ([ConsoleColor]::Black)
            $exit.Sequence | Should -BeNullOrEmpty
            $script:PstTuiConsoleWriteLog = $null
        }
    }

    Describe 'TUI tick loops' -Tag 'Unit' {
        It 'Should not call Clear or Clear-PstTuiScreen inside showcase tick loops' {
            $root = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src') 'MyPowerShellTemplates'
            $files = @(
                (Join-Path (Join-Path $root 'Private') 'Tui\Show-PstTuiShowcaseApp.ps1'),
                (Join-Path (Join-Path $root 'Private') 'Tui\PstTui.Widget.ps1')
            )
            foreach ($file in $files) {
                $source = Get-Content -Path $file -Raw
                $source | Should -Not -Match 'Clear-PstTuiScreen'
                $source | Should -Not -Match '\[Console\]::Clear\(\)'
            }
        }
    }
}
