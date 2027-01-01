$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates'
Import-Module $script:ModulePath -Force

Describe 'Inline TUI public surface' -Tag 'Unit' {
    It 'Should export the inline commands' {
        foreach ($name in @(
                'Read-PstInlineMenu',
                'Read-PstInlineCheckbox',
                'Read-PstInlineConfirm',
                'Write-PstInlineSpinner',
                'Write-PstInlineProgress',
                'Measure-PstTuiRender'
            )) {
            $command = Get-Command -Name $name -ErrorAction Stop
            $command.CommandType | Should -Be 'Function'
        }
    }
}

InModuleScope 'MyPowerShellTemplates' {

    Describe 'Inline TUI rendering strings' -Tag 'Unit' {
        It 'Should mark the selected inline menu row' {
            $lines = @(Format-PstInlineMenu -Item @('Build', 'Test', 'Quit') -SelectedIndex 1 -Title 'Actions' -Width 40)
            $lines[0] | Should -Match 'Actions'
            $lines[1] | Should -Match 'Build'
            $lines[2] | Should -Match '>'
            $lines[2] | Should -Match 'Test'
            $lines[-1] | Should -Match 'Enter Select'
        }

        It 'Should render checkbox marks and the current row' {
            $lines = @(Format-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false) -SelectedIndex 1 -Title 'Pick' -Width 40)
            ($lines -join "`n") | Should -Match '\[x\] Public'
            ($lines -join "`n") | Should -Match '> \[ \] Tests'
        }

        It 'Should render a yes/no confirm line' {
            $lines = @(Format-PstInlineConfirm -Prompt 'Continue?' -SelectedIndex 0 -Width 40)
            $lines[0] | Should -Match 'Continue\?'
            $lines[1] | Should -Match '> Yes'
            $lines[1] | Should -Match 'No'
        }

        It 'Should format a single-line progress bar and spinner' {
            $bar = Format-PstInlineProgressLine -Percent 50 -Label 'Copy' -Ascii
            $bar | Should -Match 'Copy'
            $bar | Should -Match '50%'
            $bar | Should -Not -Match '[\r\n]'

            $spin = Format-PstInlineSpinnerLine -Index 0 -Label 'Working...' -Ascii
            $spin | Should -Match 'Working\.\.\.'
            $spin | Should -Not -Match '[\r\n]'

            $done = Format-PstInlineSpinnerLine -Index 0 -Label 'Working...' -Done -Ascii
            $done | Should -Match '\[OK\]'
        }
    }

    Describe 'Inline TUI selection state' -Tag 'Unit' {
        It 'Should wrap inline menu movement with the shared index helper' {
            Move-PstTuiMenuIndex -Index 0 -Count 3 -Delta -1 | Should -Be 2
            $lines = @(Format-PstInlineMenu -Item @('A', 'B', 'C') -SelectedIndex 2 -Width 20)
            $lines[2] | Should -Match '> C'
        }

        It 'Should toggle one inline checkbox without changing the others' {
            $state = @(Switch-PstTuiCheckedItem -Checked @($false, $true, $false) -Index 0)
            $state[0] | Should -BeTrue
            $state[1] | Should -BeTrue
            $state[2] | Should -BeFalse
        }
    }
}

Describe 'Inline TUI non-interactive fallback' -Tag 'Unit' {
    It 'Should return the first menu item when the host is not interactive' {
        $index = Read-PstInlineMenu -Item @('Build', 'Test') -Title 'Pick'
        $index | Should -Be 0
    }

    It 'Should keep checkbox defaults when the host is not interactive' {
        $state = Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($true, $false)
        $state[0] | Should -BeTrue
        $state[1] | Should -BeFalse
    }

    It 'Should answer No to confirm unless DefaultYes is set' {
        Read-PstInlineConfirm -Prompt 'Continue?' | Should -BeFalse
        Read-PstInlineConfirm -Prompt 'Continue?' -DefaultYes | Should -BeTrue
    }

    It 'Should print a finished spinner and progress line without animating' {
        $spin = Write-PstInlineSpinner -Label 'Working...' -DurationMilliseconds 10 -Ascii
        $spin | Should -BeNullOrEmpty
        { Write-PstInlineProgress -Percent 100 -Label 'Copy' -Ascii } | Should -Not -Throw
    }
}

Describe 'Inline TUI script generation' -Tag 'Unit' {
    It 'Should scaffold an Inline script for PowerShell 5.1 and 7' {
        foreach ($version in @('5.1', '7')) {
            $name = 'InlineGuide' + ($version -replace '\.', '')
            New-PstTuiScript -Name $name -Path $TestDrive -Template Inline -PSVersion $version -Force
            $path = Join-Path $TestDrive ($name + '.ps1')
            Test-Path -Path $path | Should -BeTrue
            $tokens = $null
            $errors = $null
            [void][System.Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors)
            @($errors).Count | Should -Be 0
            $source = Get-Content -Path $path -Raw
            $source | Should -Match 'inline TUI'
            $source | Should -Match 'Write-Host \("`r"'
            $source | Should -Not -Match '\[\?1049h'
            if ($version -eq '5.1') {
                $source | Should -Match '#Requires -Version 5.1'
                $source | Should -Not -Match '\$PSStyle'
            }
            else {
                $source | Should -Match '#Requires -Version 7.2'
            }
        }
    }

    It 'Should scaffold an InlineTui function' {
        Push-Location $TestDrive
        try {
            New-PstFunction -Verb Show -Noun InlineDemo -Template InlineTui -PSVersion 5.1 -Force
            $path = Join-Path $TestDrive 'Show-InlineDemo.ps1'
            Test-Path -Path $path | Should -BeTrue
            $source = Get-Content -Path $path -Raw
            $source | Should -Match 'function Show-InlineDemo'
            $source | Should -Match 'inline TUI'
        }
        finally {
            Pop-Location
        }
    }
}

Describe 'TUI render benchmark' -Tag 'Unit' {
    It 'Should report fullscreen and inline timings' {
        $rows = @(Measure-PstTuiRender -Iterations 3)
        $rows.Count | Should -BeGreaterThan 3
        @($rows.Mode) | Should -Contain 'Fullscreen'
        @($rows.Mode) | Should -Contain 'Inline'
        foreach ($row in $rows) {
            $row.AverageMs | Should -BeGreaterThan -1
            $row.Name | Should -Not -BeNullOrEmpty
        }
    }

    It 'Should keep an inline menu format cheaper than a fullscreen chrome compose' -Skip:($env:PST_SKIP_PERF_TESTS -eq 'true') {
        $rows = @(Measure-PstTuiRender -Iterations 6)
        $full = $rows | Where-Object { $_.Name -eq 'Fullscreen chrome and menu compose' }
        $inline = $rows | Where-Object { $_.Name -eq 'Inline menu format' }
        $full.AverageMs | Should -BeGreaterThan $inline.AverageMs
    }
}
