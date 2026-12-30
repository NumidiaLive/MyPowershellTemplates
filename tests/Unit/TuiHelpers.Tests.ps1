$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates'
Import-Module $script:ModulePath -Force

InModuleScope 'MyPowerShellTemplates' {

    Describe 'TUI menu navigation state' -Tag 'Unit' {
        It 'Should wrap the selected index in both directions' {
            Move-PstTuiMenuIndex -Index 0 -Count 3 -Delta -1 | Should -Be 2
            Move-PstTuiMenuIndex -Index 2 -Count 3 -Delta 1 | Should -Be 0
            Move-PstTuiMenuIndex -Index 1 -Count 3 -Delta 1 | Should -Be 2
        }

        It 'Should return zero when the menu is empty' {
            Move-PstTuiMenuIndex -Index 4 -Count 0 -Delta 1 | Should -Be 0
        }
    }

    Describe 'TUI checkbox toggling' -Tag 'Unit' {
        It 'Should toggle one item and leave the others unchanged' {
            $result = Switch-PstTuiCheckedItem -Checked @($false, $true, $false) -Index 1
            $result[0] | Should -BeFalse
            $result[1] | Should -BeFalse
            $result[2] | Should -BeFalse

            $again = Switch-PstTuiCheckedItem -Checked $result -Index 0
            $again[0] | Should -BeTrue
            $again[1] | Should -BeFalse
        }

        It 'Should ignore an index outside the list' {
            $result = Switch-PstTuiCheckedItem -Checked @($true, $false) -Index 9
            $result[0] | Should -BeTrue
            $result[1] | Should -BeFalse
        }
    }

    Describe 'TUI radio index clamping' -Tag 'Unit' {
        It 'Should clamp the selected radio index into range' {
            Resolve-PstTuiRadioIndex -Index -4 -Count 3 | Should -Be 0
            Resolve-PstTuiRadioIndex -Index 9 -Count 3 | Should -Be 2
            Resolve-PstTuiRadioIndex -Index 1 -Count 3 | Should -Be 1
        }
    }

    Describe 'TUI progress bar strings' -Tag 'Unit' {
        It 'Should render a classic bar at 0, 50, and 100 percent' {
            Format-PstTuiProgressBar -Percent 0 -Width 10 -Style Classic | Should -Be '[----------]   0%'
            Format-PstTuiProgressBar -Percent 50 -Width 10 -Style Classic | Should -Be '[#####-----]  50%'
            Format-PstTuiProgressBar -Percent 100 -Width 10 -Style Classic | Should -Be '[##########] 100%'
        }

        It 'Should clamp out-of-range percentages' {
            Format-PstTuiProgressBar -Percent -10 -Width 10 -Style Classic | Should -Be '[----------]   0%'
            Format-PstTuiProgressBar -Percent 150 -Width 10 -Style Classic | Should -Be '[##########] 100%'
        }

        It 'Should render a modern block bar unless ASCII fallback is requested' {
            $modern = Format-PstTuiProgressBar -Percent 50 -Width 8 -Style Modern
            $modern | Should -Match '50%'
            $modern | Should -Not -Match '\['

            $ascii = Format-PstTuiProgressBar -Percent 50 -Width 10 -Style Modern -Ascii
            $ascii | Should -Be '[#####-----]  50%'
        }
    }

    Describe 'TUI spinner frames' -Tag 'Unit' {
        It 'Should return classic ASCII spinner frames' {
            Get-PstTuiSpinnerFrame -Index 0 -Style Classic | Should -Be '|'
            Get-PstTuiSpinnerFrame -Index 1 -Style Classic | Should -Be '/'
            Get-PstTuiSpinnerFrame -Index 2 -Style Classic | Should -Be '-'
            Get-PstTuiSpinnerFrame -Index 3 -Style Classic | Should -Be '\'
            Get-PstTuiSpinnerFrame -Index 4 -Style Classic | Should -Be '|'
        }

        It 'Should return circle and braille frames for modern styles' {
            Get-PstTuiSpinnerFrame -Index 0 -Style Circle | Should -Be ([string][char]0x25D0)
            Get-PstTuiSpinnerFrame -Index 1 -Style Circle | Should -Be ([string][char]0x25D3)
            Get-PstTuiSpinnerFrame -Index 0 -Style Braille | Should -Be ([string][char]0x280B)
        }

        It 'Should return only ASCII spinner frames when ASCII mode is requested' {
            foreach ($style in @('Classic', 'Circle', 'Braille')) {
                for ($i = 0; $i -lt 8; $i++) {
                    $frame = Get-PstTuiSpinnerFrame -Index $i -Style $style -Ascii
                    $frame | Should -Not -BeNullOrEmpty
                    foreach ($ch in $frame.ToCharArray()) {
                        [int][char]$ch | Should -BeLessThan 128
                    }
                }
            }
            Get-PstTuiSpinnerFrame -Index 0 -Style Circle -Ascii | Should -Be '.'
            Get-PstTuiSpinnerFrame -Index 2 -Style Circle -Ascii | Should -Be 'O'
            Get-PstTuiSpinnerFrame -Index 0 -Style Braille -Ascii | Should -Be '[=  ]'
        }

        It 'Should format a spinner line as a single line with cycling frames' {
            $first = Format-PstTuiSpinnerLine -Index 0 -Style Classic -Label 'Working...'
            $second = Format-PstTuiSpinnerLine -Index 1 -Style Classic -Label 'Working...'
            $wrap = Format-PstTuiSpinnerLine -Index 4 -Style Classic -Label 'Working...'
            $first | Should -Be '|  Working...'
            $second | Should -Be '/  Working...'
            $wrap | Should -Be '|  Working...'
            $first | Should -Not -Match '[\r\n]'
            $second | Should -Not -Match '[\r\n]'

            $done = Format-PstTuiSpinnerLine -Index 0 -Style Classic -Label 'Working...' -Done
            $done | Should -Be '[OK]  Working...'
            $done | Should -Not -Match '[\r\n]'
        }
    }

    Describe 'TUI ASCII box fallback' -Tag 'Unit' {
        It 'Should return ASCII corners when ForceAscii is set' {
            $box = Get-PstTuiBoxDrawingSet -ForceAscii
            $box.TopLeft | Should -Be '+'
            $box.Horizontal | Should -Be '-'
            $box.Vertical | Should -Be '|'
        }

        It 'Should draw a titled box as strings' {
            $box = Get-PstTuiBoxDrawingSet -ForceAscii
            $lines = @(Format-PstTuiBox -Width 12 -Height 4 -Title 'Hi' -Box $box)
            $lines.Count | Should -Be 4
            $lines[0] | Should -Match '^\+ Hi '
            $lines[0] | Should -Match '\+$'
            $lines[-1] | Should -Match '^\+.*\+$'
        }
    }

    Describe 'TUI theme fallback' -Tag 'Unit' {
        It 'Should resolve Auto to Terminal' {
            Resolve-PstTuiStyle -Style Auto -UseVirtualTerminal $false | Should -Be 'Terminal'
            Resolve-PstTuiStyle -Style Modern -UseVirtualTerminal $false | Should -Be 'Terminal'
            Resolve-PstTuiStyle -Style Classic -UseVirtualTerminal $true | Should -Be 'Classic'
        }

        It 'Should keep Terminal values when Modern cannot start' {
            $theme = Get-PstTuiTheme -Style Modern -UseVirtualTerminal $false
            $theme.Style | Should -Be 'Terminal'
            $theme.UseVirtualTerminal | Should -BeFalse
            $theme.PreserveBackground | Should -BeTrue
            $theme.ProgressStyle | Should -Be 'Classic'
            $theme.SpinnerStyle | Should -Be 'Classic'
            $theme.TitleForeground | Should -Be ([ConsoleColor]::Cyan)
            if (Test-PstTuiUnicodeAvailable) {
                $theme.Box.TopLeft | Should -Not -BeNullOrEmpty
            }
            else {
                $theme.Box.TopLeft | Should -Be '+'
            }
        }

        It 'Should enable Modern only on PowerShell 7 with virtual terminal' -Skip:($PSVersionTable.PSVersion.Major -lt 7) {
            Resolve-PstTuiStyle -Style Modern -UseVirtualTerminal $true | Should -Be 'Modern'
            $theme = Get-PstTuiTheme -Style Modern -UseVirtualTerminal $true -UseTrueColor $false
            $theme.Style | Should -Be 'Modern'
            $theme.ProgressStyle | Should -Be 'Modern'
            $theme.SpinnerStyle | Should -Be 'Circle'
        }
    }

    Describe 'TUI input validation' -Tag 'Unit' {
        It 'Should reject an empty mandatory value' {
            $result = Test-PstTuiInputValue -Value '  ' -Mandatory
            $result.IsValid | Should -BeFalse
        }

        It 'Should accept a value that matches the pattern' {
            $result = Test-PstTuiInputValue -Value 'UserData' -Mandatory -Pattern '^[A-Za-z][A-Za-z0-9]*$'
            $result.IsValid | Should -BeTrue
            $result.Value | Should -Be 'UserData'
        }

        It 'Should canonicalise a ValidateSet value' {
            $result = Test-PstTuiInputValue -Value 'standard' -ValidateSet @('Basic', 'Standard', 'Advanced')
            $result.IsValid | Should -BeTrue
            $result.Value | Should -Be 'Standard'
        }
    }

    Describe 'TUI menu and list rendering' -Tag 'Unit' {
        It 'Should mark the selected menu row' {
            $lines = @(Format-PstTuiMenu -Item @('One', 'Two') -SelectedIndex 1 -Width 12)
            $lines[0] | Should -Match '^  One'
            $lines[1] | Should -Match '^> Two'
        }

        It 'Should render checkbox and radio marks' {
            $checks = @(Format-PstTuiCheckboxList -Item @('A', 'B') -Checked @($true, $false) -SelectedIndex 0 -Width 16)
            $checks[0] | Should -Match '\[x\] A'
            $checks[1] | Should -Match '\[ \] B'

            $radios = @(Format-PstTuiRadioList -Item @('Yes', 'No') -SelectedIndex 1 -Width 16)
            $radios[0] | Should -Match '\( \) Yes'
            $radios[1] | Should -Match '\(\*\) No'
        }
    }
}
