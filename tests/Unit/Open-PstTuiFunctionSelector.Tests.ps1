# Import the module at file scope (before discovery) so InModuleScope works
$script:ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot '..') '..') 'src/MyPowerShellTemplates'
Import-Module $script:ModulePath -Force

AfterAll {
    # Restore automation mode to off in case a test left it on
    $Global:PstAutomationMode = $false
}

# ---------------------------------------------------------------------------
# Get-PstPublicFunction  (private — must use InModuleScope)
# ---------------------------------------------------------------------------
InModuleScope 'MyPowerShellTemplates' {

    Describe 'Get-PstPublicFunction' -Tag 'Unit' {

        Context 'When the module is imported' {
            It 'Should return an array of PSCustomObjects' {
                $result = Get-PstPublicFunction
                $result | Should -Not -BeNullOrEmpty
                $result | ForEach-Object {
                    $_ | Should -BeOfType [PSCustomObject]
                }
            }

            It 'Should include Name and Synopsis on every item' {
                $result = Get-PstPublicFunction
                foreach ($item in $result) {
                    $item.PSObject.Properties.Name | Should -Contain 'Name'
                    $item.PSObject.Properties.Name | Should -Contain 'Synopsis'
                    $item.Name | Should -Not -BeNullOrEmpty
                }
            }

            It 'Should exclude utility/selector functions from the list' {
                $result = Get-PstPublicFunction
                $names = $result.Name
                $names | Should -Not -Contain 'Open-PstTuiFunctionSelector'
                $names | Should -Not -Contain 'Open-PstGuiFunctionSelector'
                $names | Should -Not -Contain 'Get-PstAutomationMode'
                $names | Should -Not -Contain 'Set-PstAutomationMode'
            }

            It 'Should include the core template functions' {
                $result = Get-PstPublicFunction
                $names = $result.Name
                $names | Should -Contain 'New-PstFunction'
                $names | Should -Contain 'New-PstModule'
                $names | Should -Contain 'New-PstScript'
            }

            It 'Should return results sorted alphabetically by Name' {
                $result = Get-PstPublicFunction
                $sorted = $result | Sort-Object -Property Name
                for ($i = 0; $i -lt $result.Count; $i++) {
                    $result[$i].Name | Should -Be $sorted[$i].Name
                }
            }
        }
    }

} # End InModuleScope — Get-PstPublicFunction

# ---------------------------------------------------------------------------
# Open-PstTuiFunctionSelector
# ---------------------------------------------------------------------------
Describe 'Open-PstTuiFunctionSelector' {

    # ------------------------------------------------------------------------
    # Automation mode guard — set the global flag so the guard always fires
    # (also covers the CI=true path that flips the same code path).
    # ------------------------------------------------------------------------
    Context 'When running in automation mode (Global flag)' {
        BeforeEach {
            $Global:PstAutomationMode = $true
        }
        AfterEach {
            $Global:PstAutomationMode = $false
        }

        It 'Should throw a terminating error' {
            { Open-PstTuiFunctionSelector } | Should -Throw
        }
    }

    # ------------------------------------------------------------------------
    # All interactive tests share a common setup that:
    #   - Disables the global automation flag
    #   - Clears CI env vars so Test-AutomationMode returns false
    #   - Mocks the display cmdlets so nothing reaches the console
    # ------------------------------------------------------------------------
    Context 'Interactive mode (automation disabled)' {
        BeforeAll {
            # Save and neutralise every env var that Test-AutomationMode checks
            $script:savedCI             = $env:CI
            $script:savedGitHubActions  = $env:GITHUB_ACTIONS
            $env:CI            = $null
            $env:GITHUB_ACTIONS = $null
        }
        AfterAll {
            $env:CI             = $script:savedCI
            $env:GITHUB_ACTIONS = $script:savedGitHubActions
        }
        BeforeEach {
            $Global:PstAutomationMode = $false
            Mock -CommandName Clear-Host  -MockWith {} -ModuleName MyPowerShellTemplates
            Mock -CommandName Write-Host  -MockWith {} -ModuleName MyPowerShellTemplates
            Mock -CommandName Start-Sleep -MockWith {} -ModuleName MyPowerShellTemplates
        }
        AfterEach {
            $Global:PstAutomationMode = $false
        }

        # --------------------------------------------------------------------
        # Empty function list
        # --------------------------------------------------------------------
        Context 'When no public functions are returned' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith { return @() }
                Mock -CommandName Write-Warning -ModuleName MyPowerShellTemplates -MockWith {}
            }

            It 'Should write a warning and exit cleanly without throwing' {
                { Open-PstTuiFunctionSelector } | Should -Not -Throw
            }

            It 'Should invoke Write-Warning exactly once' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName Write-Warning -Exactly 1 -ModuleName MyPowerShellTemplates
            }
        }

        # --------------------------------------------------------------------
        # Q to quit immediately
        # --------------------------------------------------------------------
        Context 'When user inputs Q to quit at the main prompt' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }

                $script:readHostCalls = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $script:readHostCalls++
                    return 'Q'
                }
            }

            It 'Should exit cleanly without error' {
                { Open-PstTuiFunctionSelector } | Should -Not -Throw
            }

            It 'Should call Read-Host at least once' {
                Open-PstTuiFunctionSelector
                $script:readHostCalls | Should -BeGreaterOrEqual 1
            }
        }

        # --------------------------------------------------------------------
        # Invalid selection then quit
        # --------------------------------------------------------------------
        Context 'When user enters an out-of-range selection then quits' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }

                $script:callCount = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $script:callCount++
                    if ($script:callCount -eq 1) { return '99' }  # invalid — only 1 function
                    return 'Q'
                }
            }

            It 'Should not throw' {
                { Open-PstTuiFunctionSelector } | Should -Not -Throw
            }

            It 'Should re-prompt (Read-Host called more than once)' {
                Open-PstTuiFunctionSelector
                $script:callCount | Should -BeGreaterThan 1
            }
        }

        # --------------------------------------------------------------------
        # Valid selection with all required params supplied → function invoked
        # Read-Host sequence:
        #   [0] main prompt → '1'        (select New-PstFunction)
        #   [1] Verb        → 'Get'      (mandatory)
        #   [2] Noun        → 'TestNoun' (mandatory)
        #   [3] Complexity  → ''         (optional, skip)
        #   [4] OutputPath  → ''         (optional, skip)
        #   [5] after exec  → 'Q'        (quit)
        # --------------------------------------------------------------------
        Context 'When user selects a function and supplies required params' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }
                Mock -CommandName New-PstFunction -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', 'Get', 'TestNoun', '', '', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should not throw' {
                { Open-PstTuiFunctionSelector } | Should -Not -Throw
            }

            It 'Should invoke New-PstFunction exactly once' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstFunction -Exactly 1 -ModuleName MyPowerShellTemplates
            }
        }

        # --------------------------------------------------------------------
        # Missing mandatory param — function must NOT be invoked
        # Read-Host sequence:
        #   [0] main prompt  → '1'   (select New-PstFunction)
        #   [1] Verb (mand.) → ''    (empty — fail validation)
        #   [2] 'Press Enter' prompt → ''  (return to menu)
        #   [3] main prompt  → 'Q'   (quit)
        # --------------------------------------------------------------------
        Context 'When user skips a mandatory parameter' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }
                Mock -CommandName New-PstFunction -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', '', '', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should not throw' {
                { Open-PstTuiFunctionSelector } | Should -Not -Throw
            }

            It 'Should not invoke New-PstFunction when mandatory param is skipped' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstFunction -Exactly 0 -ModuleName MyPowerShellTemplates
            }
        }
    }
}
