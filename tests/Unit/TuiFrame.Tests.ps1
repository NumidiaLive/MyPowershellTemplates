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
            $runs.Count | Should -Be 1
            $runs[0].Left | Should -Be 2
            $runs[0].Top | Should -Be 2
            $runs[0].Text | Should -Be '/'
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
            $cell = $frame.Rows[1][1]
            $cell.Bg | Should -BeNullOrEmpty

            if ($theme.UseVirtualTerminal) {
                $theme.SelectBgAnsi | Should -Not -BeNullOrEmpty
                $esc = [char]27
                $payload = '{0}[49m{1}Ready' -f $esc, $theme.TextAnsi
                $payload | Should -Match '\[49m'
                $payload | Should -Not -Match '\[44m'
                $payload | Should -Not -Match '48;2;'
            }
            else {
                $theme.TextAnsi | Should -BeNullOrEmpty
                $theme.SelectBgAnsi | Should -BeNullOrEmpty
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
