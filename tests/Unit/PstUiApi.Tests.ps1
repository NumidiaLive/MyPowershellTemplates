BeforeAll {
    $script:ModulePath = (Resolve-Path -Path (Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates/MyPowerShellTemplates.psd1')).Path
    Import-Module $script:ModulePath -Force
}

Describe 'Public UI API surface' -Tag 'Unit' {
    It 'Should export the display-mode UI commands' {
        foreach ($name in @(
                'Get-PstUiCapability',
                'Read-PstUiMenu',
                'Read-PstUiCheckbox',
                'Read-PstUiConfirm',
                'Read-PstUiRadio',
                'Read-PstUiInput',
                'Show-PstUiMessage',
                'Show-PstUiList',
                'Show-PstUiTable',
                'Write-PstUiSpinner',
                'Write-PstUiProgress'
            )) {
            $command = Get-Command -Name $name -ErrorAction Stop
            if ($name -ne 'Get-PstUiCapability') {
                $command.Parameters.Keys | Should -Contain 'DisplayMode'
            }
        }
    }

    It 'Should report CLI as the recommended mode when the host is not interactive' {
        $capability = Get-PstUiCapability
        $capability.SupportsCli | Should -BeTrue
        if (-not $capability.Interactive) {
            $capability.RecommendedMode | Should -Be 'Cli'
            $capability.SupportsInline | Should -BeFalse
            $capability.SupportsFullscreen | Should -BeFalse
        }
    }
}

InModuleScope 'MyPowerShellTemplates' {
    Describe 'UI display mode resolution' -Tag 'Unit' {
        It 'Should resolve Auto to Cli when the host is not interactive' {
            if (-not (Test-PstUiInteractiveHost)) {
                Resolve-PstUiDisplayMode -DisplayMode Auto | Should -Be 'Cli'
                Resolve-PstUiDisplayMode -DisplayMode Fullscreen | Should -Be 'Cli'
                Resolve-PstUiDisplayMode -DisplayMode Inline -NonInteractive | Should -Be 'Cli'
            }
        }

        It 'Should format a plain table without ANSI sequences' {
            $rows = @(
                [PSCustomObject]@{ Name = 'Cash'; Amount = 10 }
                [PSCustomObject]@{ Name = 'Food'; Amount = 4 }
            )
            $lines = @(Format-PstUiPlainTable -InputObject $rows -Property @('Name', 'Amount'))
            $lines[0] | Should -Match 'Name'
            $lines[1] | Should -Match 'Cash'
            foreach ($line in $lines) {
                Test-PstUiTextHasAnsi -Text $line | Should -BeFalse
            }
        }
    }
}

Describe 'Public UI helpers in a non-interactive host' -Tag 'Unit' {
    It 'Should return the default menu index without hanging' {
        Read-PstUiMenu -Item @('Build', 'Test') -DefaultIndex 1 -DisplayMode Fullscreen | Should -Be 1
        Read-PstUiMenu -Item @('Build', 'Test') -NonInteractive | Should -Be 0
        Read-PstUiRadio -Item @('Stable', 'Preview') -DefaultIndex 1 -NonInteractive | Should -Be 1
        Read-PstUiInput -Prompt 'Name' -Default 'MyModule' -NonInteractive | Should -Be 'MyModule'
        { Show-PstUiMessage -Message 'Saved' -Kind Info -NonInteractive } | Should -Not -Throw
        Read-PstInlineMenu -Item @('Build', 'Test') -DefaultIndex 1 -NonInteractive | Should -Be 1
    }

    It 'Should keep checkbox defaults without hanging' {
        $state = Read-PstUiCheckbox -Item @('Public', 'Tests') -Checked @($true, $false) -DisplayMode Inline
        $state[0] | Should -BeTrue
        $state[1] | Should -BeFalse
        $forced = Read-PstInlineCheckbox -Item @('Public', 'Tests') -Checked @($false, $true) -NonInteractive
        $forced[1] | Should -BeTrue
    }

    It 'Should return the confirm default without hanging' {
        Read-PstUiConfirm -Prompt 'Continue?' -DisplayMode Fullscreen | Should -BeFalse
        Read-PstUiConfirm -Prompt 'Continue?' -DefaultYes -NonInteractive | Should -BeTrue
        Read-PstInlineConfirm -Prompt 'Continue?' -NonInteractive | Should -BeFalse
    }

    It 'Should display list and table rows and return the original objects' {
        $list = @(Show-PstUiList -Item @('Accounts', 'Budgets') -Title 'Modules' -NonInteractive)
        $list | Should -Be @('Accounts', 'Budgets')

        $rows = @([PSCustomObject]@{ Name = 'Cash'; Amount = 10 })
        $shown = @(Show-PstUiTable -InputObject $rows -Property @('Name', 'Amount') -NonInteractive)
        $shown[0].Name | Should -Be 'Cash'
    }

    It 'Should finish spinner and progress without ANSI on a redirected host' {
        $spin = Write-PstUiSpinner -Label 'Working...' -DurationMilliseconds 5000 -DisplayMode Inline -Ascii
        $spin.Completed | Should -BeTrue
        $spin.DisplayMode | Should -Be 'Cli'

        $progress = Write-PstUiProgress -Percent 40 -Label 'Copy' -DisplayMode Fullscreen -Ascii
        $progress.Percent | Should -Be 40
        $progress.DisplayMode | Should -Be 'Cli'
    }

    It 'Should not hang when invoked from pwsh -NoProfile -Command' {
        $module = $script:ModulePath
        $command = @"
Import-Module -Name '$module' -Force

`$index = Read-PstUiMenu -Item @('One','Two') -DisplayMode Fullscreen
`$ok = Read-PstUiConfirm -Prompt 'Go?' -DisplayMode Inline
Write-Output ('RESULT:{0}:{1}' -f `$index, `$ok)
"@
        $exe = (Get-Process -Id $PID).Path
        $stdout = & $exe -NoProfile -Command $command
        $text = @($stdout) -join "`n"
        $text | Should -Match 'RESULT:0:False'
        $text.Contains([string][char]27) | Should -BeFalse
    }
}
