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
                $names | Should -Not -Contain 'New-PstModuleManifest'
                $names | Should -Not -Contain 'Show-PstTuiShowcase'
                $names | Should -Not -Contain 'Read-PstInlineMenu'
                $names | Should -Not -Contain 'Measure-PstTuiRender'
                $names | Should -Not -Contain 'Get-PstUiCapability'
                $names | Should -Not -Contain 'Read-PstUiMenu'
            }

            It 'Should include the core template functions' {
                $result = Get-PstPublicFunction
                $names = $result.Name
                $names | Should -Contain 'New-PstFunction'
                $names | Should -Contain 'New-PstModule'
                $names | Should -Contain 'New-PstScript'
                $names | Should -Contain 'New-PstTuiScript'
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

    Describe 'TUI parameter prompts' -Tag 'Unit' {
        It 'Should prompt only for parameters the real command defines' {
            $map = Get-PstTuiParameterMap
            $map.Keys.Count | Should -BeGreaterThan 0

            foreach ($functionName in @($map.Keys)) {
                $command = Get-Command -Name $functionName -ErrorAction Stop
                foreach ($paramDef in @($map[$functionName])) {
                    $command.Parameters.ContainsKey($paramDef.Name) | Should -BeTrue
                }
            }
        }

        It 'Should not offer New-PstModuleManifest in the menu' {
            $names = @(Get-PstPublicFunction).Name
            $names | Should -Not -Contain 'New-PstModuleManifest'
            $map = Get-PstTuiParameterMap
            @($map.Keys) | Should -Not -Contain 'New-PstModuleManifest'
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
        #   [4] Synopsis    → ''         (optional, skip)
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

            It 'Should not pass UseGenerator when Complexity is skipped' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstFunction -Exactly 1 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $Verb -eq 'Get' -and
                    $Noun -eq 'TestNoun' -and
                    $UseGenerator -ne $true -and
                    [string]::IsNullOrEmpty($Complexity)
                }
            }
        }

        # --------------------------------------------------------------------
        # Complexity entered → generator path
        # Read-Host sequence:
        #   [0] main prompt → '1'
        #   [1] Verb        → 'Get'
        #   [2] Noun        → 'TestNoun'
        #   [3] Complexity  → 'standard' (canonicalised to Standard)
        #   [4] Synopsis    → ''
        #   [5] after exec  → 'Q'
        # --------------------------------------------------------------------
        Context 'When user enters a Complexity value for New-PstFunction' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }
                Mock -CommandName New-PstFunction -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', 'Get', 'TestNoun', 'standard', '', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should invoke New-PstFunction with UseGenerator and the given Complexity' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstFunction -Exactly 1 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $UseGenerator -eq $true -and
                    $Complexity -eq 'Standard' -and
                    $Verb -eq 'Get' -and
                    $Noun -eq 'TestNoun'
                }
            }
        }

        # --------------------------------------------------------------------
        # New-PstScript Complexity
        #   [0] select '1'
        #   [1] Name
        #   [2] Complexity Basic
        #   [3] Synopsis skip
        #   [4] quit
        # --------------------------------------------------------------------
        Context 'When user enters a Complexity value for New-PstScript' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstScript'; Synopsis = 'Create a script' })
                }
                Mock -CommandName New-PstScript -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', 'DataProcessor', 'Basic', '', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should invoke New-PstScript with UseGenerator and the given Complexity' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstScript -Exactly 1 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $UseGenerator -eq $true -and
                    $Complexity -eq 'Basic' -and
                    $Name -eq 'DataProcessor'
                }
            }
        }

        # --------------------------------------------------------------------
        # New-PstModule Complexity
        #   [0] select '1'
        #   [1] Path
        #   [2] Complexity Advanced
        #   [3] quit
        # --------------------------------------------------------------------
        Context 'When user enters a Complexity value for New-PstModule' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstModule'; Synopsis = 'Create a module' })
                }
                Mock -CommandName New-PstModule -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', './out/DemoModule', 'Advanced', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should invoke New-PstModule with UseGenerator and the given Complexity' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName New-PstModule -Exactly 1 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $UseGenerator -eq $true -and
                    $Complexity -eq 'Advanced' -and
                    $Path -eq './out/DemoModule'
                }
            }
        }

        # --------------------------------------------------------------------
        # Invalid Complexity is warned and not passed through.
        #   [0] select '1'
        #   [1] Verb
        #   [2] Noun
        #   [3] Complexity 'Complex' (legacy ComplexityLevel — not valid here)
        #   [4] Complexity 'Advanced' (accepted)
        #   [5] Synopsis skip
        #   [6] quit
        # --------------------------------------------------------------------
        Context 'When user enters an invalid Complexity value' {
            BeforeEach {
                Mock -CommandName Get-PstPublicFunction -ModuleName MyPowerShellTemplates -MockWith {
                    return @([PSCustomObject]@{ Name = 'New-PstFunction'; Synopsis = 'Create a function' })
                }
                Mock -CommandName New-PstFunction -ModuleName MyPowerShellTemplates -MockWith {}
                Mock -CommandName Write-Warning -ModuleName MyPowerShellTemplates -MockWith {}

                $script:prompts   = @('1', 'Get', 'TestNoun', 'Complex', 'Advanced', '', 'Q')
                $script:promptIdx = 0
                Mock -CommandName Read-Host -ModuleName MyPowerShellTemplates -MockWith {
                    $val = $script:prompts[$script:promptIdx]
                    $script:promptIdx++
                    return $val
                }
            }

            It 'Should warn and not pass the invalid Complexity to New-PstFunction' {
                Open-PstTuiFunctionSelector
                Should -Invoke -CommandName Write-Warning -ModuleName MyPowerShellTemplates -Times 1 -ParameterFilter {
                    $Message -like '*Complex*'
                }
                Should -Invoke -CommandName New-PstFunction -Exactly 0 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $Complexity -eq 'Complex'
                }
                Should -Invoke -CommandName New-PstFunction -Exactly 1 -ModuleName MyPowerShellTemplates -ParameterFilter {
                    $UseGenerator -eq $true -and
                    $Complexity -eq 'Advanced'
                }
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

# ---------------------------------------------------------------------------
# Open-PstGuiFunctionSelector — compatibility alias for the removed WPF selector
# ---------------------------------------------------------------------------
Describe 'Open-PstGuiFunctionSelector compatibility alias' {
    It 'Should be an exported alias for Open-PstTuiFunctionSelector' {
        $command = Get-Command -Name 'Open-PstGuiFunctionSelector' -ErrorAction Stop
        $command.CommandType | Should -Be 'Alias'
        $command.Definition | Should -Be 'Open-PstTuiFunctionSelector'
    }

    Context 'When the alias is called in automation mode' {
        BeforeEach {
            $Global:PstAutomationMode = $true
        }
        AfterEach {
            $Global:PstAutomationMode = $false
        }

        It 'Should call through to the TUI' {
            { Open-PstGuiFunctionSelector } | Should -Throw -ExpectedMessage '*Open-PstTuiFunctionSelector cannot run in automation/CI mode*'
        }
    }
}
