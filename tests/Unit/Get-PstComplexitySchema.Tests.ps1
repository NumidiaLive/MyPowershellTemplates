BeforeAll {
    # Import the function
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
}

Describe "Get-PstComplexitySchema" {
    Context "When retrieving complete schema" {
        It "Should return all complexity levels" {
            # Act
            $result = Get-PstComplexitySchema
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Keys | Should -Contain 'Basic'
            $result.Keys | Should -Contain 'Standard'
            $result.Keys | Should -Contain 'Advanced'
        }
        
        It "Should include all artifact types for each complexity level" {
            # Act
            $result = Get-PstComplexitySchema
            
            # Assert
            foreach ($complexity in @('Basic', 'Standard', 'Advanced')) {
                $result[$complexity].Keys | Should -Contain 'Function'
                $result[$complexity].Keys | Should -Contain 'Script'
                $result[$complexity].Keys | Should -Contain 'Module'
            }
        }
    }
    
    Context "When retrieving schema by complexity level" {
        It "Should return Basic complexity schema" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Keys | Should -Contain 'Function'
            $result.Keys | Should -Contain 'Script'
            $result.Keys | Should -Contain 'Module'
        }
        
        It "Should return Standard complexity schema" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Function.CmdletBinding.Enabled | Should -Be $true
        }
        
        It "Should return Advanced complexity schema" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Function.Parameters.SupportsParameterSets | Should -Be $true
        }
    }
    
    Context "When retrieving schema by artifact type" {
        It "Should return Function schemas for all complexity levels" {
            # Act
            $result = Get-PstComplexitySchema -Type Function
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Keys | Should -Contain 'Basic'
            $result.Keys | Should -Contain 'Standard'
            $result.Keys | Should -Contain 'Advanced'
        }
        
        It "Should return Script schemas for all complexity levels" {
            # Act
            $result = Get-PstComplexitySchema -Type Script
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Standard.Parameters.UseCmdletBinding | Should -Be $true
        }
        
        It "Should return Module schemas for all complexity levels" {
            # Act
            $result = Get-PstComplexitySchema -Type Module
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Advanced.Structure.Directories | Should -Contain 'Public'
        }
    }
    
    Context "When retrieving specific complexity and type" {
        It "Should return Basic Function schema" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic -Type Function
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.CmdletBinding.Enabled | Should -Be $false
            $result.Structure.BeginBlock | Should -Be $false
            $result.Structure.ProcessBlock | Should -Be $true
            $result.Structure.EndBlock | Should -Be $false
        }
        
        It "Should return Standard Function schema with correct features" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard -Type Function
            
            # Assert
            $result.CmdletBinding.Enabled | Should -Be $true
            $result.CmdletBinding.SupportsShouldProcess | Should -Be $true
            $result.Parameters.SupportsPipeline | Should -Be $true
            $result.Structure.BeginBlock | Should -Be $true
            $result.Structure.ProcessBlock | Should -Be $true
            $result.Structure.EndBlock | Should -Be $true
        }
        
        It "Should return Advanced Function schema with comprehensive features" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced -Type Function
            
            # Assert
            $result.Parameters.SupportsParameterSets | Should -Be $true
            $result.ErrorHandling.UseErrorRecord | Should -Be $true
            $result.ErrorHandling.UseThrowTerminating | Should -Be $true
            $result.Output.UseOutputType | Should -Be $true
        }
        
        It "Should return Basic Module schema with minimal structure" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic -Type Module
            
            # Assert
            $result.Structure.Directories | Should -BeNullOrEmpty
            $result.Structure.Files | Should -Contain 'ModuleName.psd1'
            $result.Structure.Files | Should -Contain 'ModuleName.psm1'
            $result.Testing.IncludeTests | Should -Be $false
        }
        
        It "Should return Standard Module schema with testing" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard -Type Module
            
            # Assert
            $result.Structure.Directories | Should -Contain 'Public'
            $result.Structure.Directories | Should -Contain 'Private'
            $result.Structure.Directories | Should -Contain 'tests'
            $result.Testing.IncludeTests | Should -Be $true
            $result.Documentation.IncludeReadme | Should -Be $true
        }
        
        It "Should return Advanced Module schema with full features" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced -Type Module
            
            # Assert
            $result.Structure.Directories | Should -Contain 'Classes'
            $result.Structure.Directories | Should -Contain 'Resources'
            $result.Structure.Directories | Should -Contain 'tests\Unit'
            $result.Structure.Directories | Should -Contain 'tests\Integration'
            $result.Testing.CodeCoverageTarget | Should -Be 90
            $result.Build.IncludeBuildScript | Should -Be $true
        }
    }
    
    Context "When validating schema structure" {
        It "Should have Description for all schemas" {
            # Act
            $schema = Get-PstComplexitySchema
            
            # Assert
            foreach ($complexity in @('Basic', 'Standard', 'Advanced')) {
                foreach ($type in @('Function', 'Script', 'Module')) {
                    $schema[$complexity][$type].Description | Should -Not -BeNullOrEmpty
                }
            }
        }
        
        It "Should have increasing feature sets across complexity levels" {
            # Act
            $basicFunc = Get-PstComplexitySchema -Complexity Basic -Type Function
            $standardFunc = Get-PstComplexitySchema -Complexity Standard -Type Function
            $advancedFunc = Get-PstComplexitySchema -Complexity Advanced -Type Function
            
            # Assert - CommentHelp example count increases
            $basicFunc.CommentHelp.ExampleCount | Should -BeLessOrEqual $standardFunc.CommentHelp.ExampleCount
            $standardFunc.CommentHelp.ExampleCount | Should -BeLessOrEqual $advancedFunc.CommentHelp.ExampleCount
            
            # Assert - Feature arrays increase
            $basicFunc.Features.Count | Should -BeLessOrEqual $standardFunc.Features.Count
            $standardFunc.Features.Count | Should -BeLessOrEqual $advancedFunc.Features.Count
        }
        
        It "Should have consistent property structure across types" {
            # Act
            $schema = Get-PstComplexitySchema
            
            # Assert - All function schemas should have same top-level keys
            $basicKeys = $schema.Basic.Function.Keys | Sort-Object
            $standardKeys = $schema.Standard.Function.Keys | Sort-Object
            $advancedKeys = $schema.Advanced.Function.Keys | Sort-Object
            
            # Core keys should be present in all
            foreach ($key in @('Description', 'CommentHelp', 'Parameters', 'ErrorHandling', 'Logging')) {
                $basicKeys | Should -Contain $key
                $standardKeys | Should -Contain $key
                $advancedKeys | Should -Contain $key
            }
        }
    }
    
    Context "When validating Basic complexity features" {
        It "Should have minimal logging for Basic functions" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic -Type Function
            
            # Assert
            $result.Logging.WriteVerbose | Should -Be $true
            $result.Logging.WriteDebug | Should -Be $false
            $result.Logging.WriteInformation | Should -Be $false
            $result.Logging.WriteProgress | Should -Be $false
        }
        
        It "Should not use CmdletBinding for Basic functions" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic -Type Function
            
            # Assert
            $result.CmdletBinding.Enabled | Should -Be $false
        }
        
        It "Should use basic error handling" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Basic -Type Function
            
            # Assert
            $result.ErrorHandling.Level | Should -Be 'Basic'
            $result.ErrorHandling.UseTryCatch | Should -Be $true
            $result.ErrorHandling.UseSpecificExceptions | Should -Be $false
        }
    }
    
    Context "When validating Standard complexity features" {
        It "Should enable CmdletBinding for Standard functions" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard -Type Function
            
            # Assert
            $result.CmdletBinding.Enabled | Should -Be $true
            $result.CmdletBinding.SupportsShouldProcess | Should -Be $true
        }
        
        It "Should use begin/process/end blocks" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard -Type Function
            
            # Assert
            $result.Structure.BeginBlock | Should -Be $true
            $result.Structure.ProcessBlock | Should -Be $true
            $result.Structure.EndBlock | Should -Be $true
        }
        
        It "Should support pipeline input" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Standard -Type Function
            
            # Assert
            $result.Parameters.SupportsPipeline | Should -Be $true
        }
    }
    
    Context "When validating Advanced complexity features" {
        It "Should support parameter sets" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced -Type Function
            
            # Assert
            $result.CmdletBinding.SupportsParameterSets | Should -Be $true
            $result.Parameters.SupportsParameterSets | Should -Be $true
        }
        
        It "Should use comprehensive error handling" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced -Type Function
            
            # Assert
            $result.ErrorHandling.Level | Should -Be 'Advanced'
            $result.ErrorHandling.UseErrorRecord | Should -Be $true
            $result.ErrorHandling.UseThrowTerminating | Should -Be $true
        }
        
        It "Should include output type constraints" {
            # Act
            $result = Get-PstComplexitySchema -Complexity Advanced -Type Function
            
            # Assert
            $result.Output.TypeConstraint | Should -Be $true
            $result.Output.UseOutputType | Should -Be $true
        }
    }
}
