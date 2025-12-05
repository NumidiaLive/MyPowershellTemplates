BeforeAll {
    # Import required functions
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\Get-PstComplexitySchema.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\Get-PstComplexityFeatures.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstBeginBlock.ps1
}

Describe "New-PstBeginBlock" {
    Context "When generating Standard complexity begin block" {
        It "Should generate begin keyword" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "begin \{"
        }
        
        It "Should include Write-Debug with function name" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Write-Debug"
            $result | Should -Match "Begin"
        }
        
        It "Should include initialization comment" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "#.*[Ii]nitial"
        }
        
        It "Should include closing brace" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "\}"
        }
    }
    
    Context "When generating Advanced complexity begin block" {
        It "Should include Write-Debug" {
            # Act
            $result = New-PstBeginBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Write-Debug"
        }
        
        It "Should include timestamp in debug message" {
            # Act
            $result = New-PstBeginBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Get-Date"
        }
        
        It "Should include initialization comment" {
            # Act
            $result = New-PstBeginBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "# Initialization"
        }
    }
    
    Context "When handling different function names" {
        It "Should include function name in debug output" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Invoke-CustomProcess"
            
            # Assert
            $result | Should -Match "MyInvocation\.MyCommand\.Name"
        }
    }
    
    Context "When validating output format" {
        It "Should return string type" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-Test"
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should have balanced braces" {
            # Act
            $result = New-PstBeginBlock -Complexity Standard -FunctionName "Get-Test"
            
            # Assert
            $openBraces = ($result.ToCharArray() | Where-Object { $_ -eq '{' }).Count
            $closeBraces = ($result.ToCharArray() | Where-Object { $_ -eq '}' }).Count
            $openBraces | Should -Be $closeBraces
        }
    }
}
