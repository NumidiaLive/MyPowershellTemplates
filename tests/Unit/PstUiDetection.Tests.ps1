$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates/MyPowerShellTemplates.psd1'
Import-Module $script:ModulePath -Force

InModuleScope 'MyPowerShellTemplates' {

    Describe 'UI interactive detection matrix' -Tag 'Unit' {
        It 'Should treat a real console as interactive even when launched with -Command' {
            Test-PstUiInteractiveState -UserInteractive $true -HostName 'ConsoleHost' | Should -BeTrue
        }

        It 'Should treat redirected stdin or stdout as non-interactive' {
            Test-PstUiInteractiveState -InputRedirected $true | Should -BeFalse
            Test-PstUiInteractiveState -OutputRedirected $true | Should -BeFalse
        }

        It 'Should treat CI environment flags as non-interactive' {
            Test-PstUiInteractiveState -Ci $true | Should -BeFalse
            Test-PstUiInteractiveState -GitHubActions $true | Should -BeFalse
            Test-PstUiInteractiveState -TfBuild $true | Should -BeFalse
        }

        It 'Should treat the -NonInteractive switch as non-interactive' {
            Test-PstUiInteractiveState -NonInteractiveSwitch $true | Should -BeFalse
        }

        It 'Should treat a non-console host as non-interactive' {
            Test-PstUiInteractiveState -HostName 'ServerRemoteHost' | Should -BeFalse
            Test-PstUiInteractiveState -HostName 'Default Host' | Should -BeFalse
            Test-PstUiInteractiveState -UserInteractive $false | Should -BeFalse
        }

        It 'Should keep automation mode non-interactive' {
            Test-PstUiInteractiveState -AutomationMode $true | Should -BeFalse
        }
    }

    Describe 'UI interactive host wiring' -Tag 'Unit' {
        It 'Should ignore -Command on the process command line' {
            Mock -CommandName Test-PstUiCommandLineSwitch -ModuleName MyPowerShellTemplates -MockWith {
                param($Name)
                return (@($Name) -contains '-Command')
            }
            Mock -CommandName Test-PstUiInteractiveState -ModuleName MyPowerShellTemplates -MockWith {
                param(
                    $Ci,
                    $GitHubActions,
                    $TfBuild,
                    $AutomationMode,
                    $UserInteractive,
                    $NonInteractiveSwitch,
                    $InputRedirected,
                    $OutputRedirected,
                    $HostName
                )
                return (-not $NonInteractiveSwitch)
            }

            Test-PstUiInteractiveHost | Should -BeTrue
            Should -Invoke -CommandName Test-PstUiCommandLineSwitch -ModuleName MyPowerShellTemplates -ParameterFilter {
                @($Name) -contains '-NonInteractive' -and @($Name) -notcontains '-Command'
            }
        }
    }
}
