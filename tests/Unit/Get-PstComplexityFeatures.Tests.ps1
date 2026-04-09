BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
}

Describe "Get-PstComplexityFeatures" {
    Context "When retrieving Function features" {
        It "Should return features for Basic Function" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Basic -Type Function
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Description | Should -Not -BeNullOrEmpty
        }
        
        It "Should return features for Standard Function" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Standard -Type Function
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.CmdletBinding.Enabled | Should -Be $true
            $result.Structure.BeginBlock | Should -Be $true
        }
        
        It "Should return features for Advanced Function" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Advanced -Type Function
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.CmdletBinding.SupportsShouldProcess | Should -Be $true
            $result.Parameters.SupportsParameterSets | Should -Be $true
        }
        
        It "Should have Structure hashtable with BeginBlock for Standard" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Standard -Type Function
            
            # Assert
            $result.Structure | Should -BeOfType [hashtable]
            $result.Structure.ContainsKey('BeginBlock') | Should -Be $true
            $result.Structure.ContainsKey('ProcessBlock') | Should -Be $true
            $result.Structure.ContainsKey('EndBlock') | Should -Be $true
        }
    }
    
    Context "When retrieving Script features" {
        It "Should return features for Basic Script" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Basic -Type Script
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Description | Should -Match "script"
        }
        
        It "Should return features for Standard Script" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Standard -Type Script
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Header.IncludeRequires | Should -Be $true
        }
        
        It "Should return features for Advanced Script" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Advanced -Type Script
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Header.IncludeRequires | Should -Be $true
        }
        
        It "Should have Sections array in Structure for Script" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Standard -Type Script
            
            # Assert
            $result.Structure | Should -BeOfType [hashtable]
            $result.Structure.ContainsKey('Sections') | Should -Be $true
        }
    }
    
    Context "When retrieving Module features" {
        It "Should return features for Basic Module" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Basic -Type Module
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Description | Should -Match "module"
        }
        
        It "Should return features for Standard Module" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Standard -Type Module
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.RootModule.ExportFunctions | Should -Not -BeNullOrEmpty
        }
        
        It "Should return features for Advanced Module" {
            # Act
            $result = Get-PstComplexityFeatures -Complexity Advanced -Type Module
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Testing.IncludeTests | Should -Be $true
        }
    }
    
    Context "When called with invalid parameters" {
        It "Should throw for invalid Complexity" {
            # Act & Assert
            { Get-PstComplexityFeatures -Complexity "Invalid" -Type Function } | Should -Throw
        }
        
        It "Should throw for invalid Type" {
            # Act & Assert
            { Get-PstComplexityFeatures -Complexity Basic -Type "Invalid" } | Should -Throw
        }
    }
}
