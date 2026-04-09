BeforeAll {
    # Import the function
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "ConvertTo-PstParameterDefinition.ps1")
}

Describe "ConvertTo-PstParameterDefinition" {
    Context "When converting string parameters" {
        It "Should convert simple string to parameter definition" {
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput "UserName"
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result.Name | Should -Be "UserName"
            $result.Type | Should -Be "string"
        }
        
        It "Should convert array of strings to parameter definitions" {
            # Arrange
            $input = @("Name", "Path", "Force")
            
            # Act
            $result = @(ConvertTo-PstParameterDefinition -ParameterInput $input)
            
            # Assert
            $result.Count | Should -Be 3
            $result[0].Name | Should -Be "Name"
            $result[1].Name | Should -Be "Path"
            $result[2].Name | Should -Be "Force"
        }
        
        It "Should set default values for string parameters" {
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput "TestParam"
            
            # Assert
            $result.Mandatory | Should -Be $false
            $result.Pipeline | Should -Be $false
            $result.Position | Should -Be $null
        }
    }
    
    Context "When converting hashtable parameters" {
        It "Should preserve Name and Type from hashtable" {
            # Arrange
            $input = @{ Name = "Count"; Type = "int" }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.Name | Should -Be "Count"
            $result.Type | Should -Be "int"
        }
        
        It "Should preserve Mandatory flag from hashtable" {
            # Arrange
            $input = @{ Name = "Path"; Mandatory = $true }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.Name | Should -Be "Path"
            $result.Mandatory | Should -Be $true
        }
        
        It "Should preserve Pipeline flag from hashtable" {
            # Arrange
            $input = @{ Name = "InputObject"; Pipeline = $true }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.Name | Should -Be "InputObject"
            $result.Pipeline | Should -Be $true
        }
        
        It "Should preserve Position from hashtable" {
            # Arrange
            $input = @{ Name = "Path"; Position = 0 }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.Position | Should -Be 0
        }
        
        It "Should preserve ValidationSet from hashtable" {
            # Arrange
            $input = @{ Name = "Level"; ValidationSet = @("Low", "Medium", "High") }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.ValidationSet | Should -Contain "Low"
            $result.ValidationSet | Should -Contain "Medium"
            $result.ValidationSet | Should -Contain "High"
        }
        
        It "Should preserve DefaultValue from hashtable" {
            # Arrange
            $input = @{ Name = "Timeout"; Type = "int"; DefaultValue = 30 }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.DefaultValue | Should -Be 30
        }
        
        It "Should preserve HelpMessage from hashtable" {
            # Arrange
            $input = @{ Name = "Path"; HelpMessage = "Enter the file path" }
            
            # Act
            $result = ConvertTo-PstParameterDefinition -ParameterInput $input
            
            # Assert
            $result.HelpMessage | Should -Be "Enter the file path"
        }
    }
    
    Context "When handling mixed input" {
        It "Should handle mixed string and hashtable parameters" {
            # Arrange
            $input = @(
                "SimpleName",
                @{ Name = "ComplexParam"; Type = "int"; Mandatory = $true }
            )
            
            # Act
            $result = @(ConvertTo-PstParameterDefinition -ParameterInput $input)
            
            # Assert
            $result.Count | Should -Be 2
            $result[0].Name | Should -Be "SimpleName"
            $result[0].Type | Should -Be "string"
            $result[1].Name | Should -Be "ComplexParam"
            $result[1].Type | Should -Be "int"
            $result[1].Mandatory | Should -Be $true
        }
    }
    
    Context "When handling edge cases" {
        It "Should return empty array for empty input" {
            # Act
            $result = @(ConvertTo-PstParameterDefinition -ParameterInput @())
            
            # Assert
            $result.Count | Should -Be 0
        }
        
        It "Should throw for null input due to validation" {
            # Act & Assert - ValidateNotNullOrEmpty throws for null
            { ConvertTo-PstParameterDefinition -ParameterInput $null } | Should -Throw
        }
    }
}
