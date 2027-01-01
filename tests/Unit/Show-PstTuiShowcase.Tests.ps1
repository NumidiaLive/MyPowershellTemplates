$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates'
Import-Module $script:ModulePath -Force

Describe 'Show-PstTuiShowcase' -Tag 'Unit' {
    Context 'Listing demos without opening the UI' {
        It 'Should export Show-PstTuiShowcase from the module' {
            $command = Get-Command -Name 'Show-PstTuiShowcase' -ErrorAction Stop
            $command.CommandType | Should -Be 'Function'
            $command.Parameters.Keys | Should -Contain 'Style'
            $command.Parameters.Keys | Should -Contain 'Mode'
            $command.Parameters.Keys | Should -Contain 'Demo'
            $command.Parameters.Keys | Should -Contain 'ListDemos'
            $command.Parameters.Keys | Should -Contain 'Ascii'
        }

        It 'Should write demo names and descriptions as objects' {
            $demos = @(Show-PstTuiShowcase -ListDemos)
            $demos.Count | Should -BeGreaterThan 5
            @($demos.Name) | Should -Contain 'Menu'
            @($demos.Name) | Should -Contain 'Checkbox'
            @($demos.Name) | Should -Contain 'Progress'
            @($demos.Name) | Should -Contain 'Spinner'
            @($demos.Name) | Should -Contain 'Input'
            foreach ($demo in $demos) {
                $demo.Name | Should -Not -BeNullOrEmpty
                $demo.Description | Should -Not -BeNullOrEmpty
                $demo.Widget | Should -Not -BeNullOrEmpty
            }
        }
    }

    Context 'Non-interactive hosts' {
        It 'Should print a clear message and exit cleanly when the console is not interactive' {
            $output = Show-PstTuiShowcase
            $output | Should -Match 'interactive console'
            $output | Should -Match 'ListDemos'
        }

        It 'Should still list demos when the host is not interactive' {
            $demos = @(Show-PstTuiShowcase -ListDemos)
            $demos.Count | Should -BeGreaterThan 0
        }

        It 'Should list inline demos without opening the UI' {
            $demos = @(Show-PstTuiShowcase -Mode Inline -ListDemos)
            @($demos.Name) | Should -Contain 'Spinner'
            @($demos.Name) | Should -Contain 'Progress'
            @($demos.Name) | Should -Contain 'Menu'
            @($demos.Name) | Should -Contain 'Checkbox'
            @($demos.Name) | Should -Contain 'Confirm'
            @($demos.Name) | Should -Contain 'TaskList'
            @($demos.Name) | Should -Contain 'Radio'
            @($demos.Name) | Should -Contain 'Typewriter'
        }

        It 'Should print a finished inline spinner snapshot when the host is not interactive' -Skip:(-not [Console]::IsInputRedirected -and [Environment]::UserInteractive -and $env:CI -ne 'true') {
            $output = @(Show-PstTuiShowcase -Mode Inline -Demo Spinner -Ascii)
            ($output -join "`n") | Should -Match 'Classic'
            ($output -join "`n") | Should -Match '\[OK\]'
        }

        It 'Should print a clear message for inline mode when the console is not interactive' {
            $output = Show-PstTuiShowcase -Mode Inline
            $output | Should -Match 'interactive console'
            $output | Should -Match 'ListDemos'
        }
    }

    Context 'Interactive gallery' {
        It 'Should skip the live gallery in CI and redirected sessions' -Skip:(-not [Console]::IsInputRedirected -and [Environment]::UserInteractive -and $env:CI -ne 'true') {
            { Show-PstTuiShowcase -Demo Menu } | Should -Not -Throw
        }
    }
}
