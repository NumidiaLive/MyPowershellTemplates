BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
    . (Join-Path $privateRoot "New-PstFunctionSignature.ps1")
}

Describe "New-PstFunctionSignature" {
    Context "When generating Basic complexity signature" {
        It "Should generate function keyword with name" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Basic
            
            # Assert
            $result | Should -Match "function Get-TestData"
        }
        
        It "Should include opening brace" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Basic
            
            # Assert
            $result | Should -Match "\{"
        }
        
        It "Should NOT include CmdletBinding for Basic" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Basic
            
            # Assert
            $result | Should -Not -Match "\[CmdletBinding"
        }
    }
    
    Context "When generating Standard complexity signature" {
        It "Should include CmdletBinding" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Standard
            
            # Assert
            $result | Should -Match "\[CmdletBinding\("
        }
        
        It "Should include SupportsShouldProcess" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Set-TestData" -Complexity Standard
            
            # Assert
            $result | Should -Match "SupportsShouldProcess"
        }
    }
    
    Context "When generating Advanced complexity signature" {
        It "Should include CmdletBinding with advanced options" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Advanced
            
            # Assert
            $result | Should -Match "\[CmdletBinding\("
        }
        
        It "Should include DefaultParameterSetName for Advanced" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-TestData" -Complexity Advanced
            
            # Assert
            $result | Should -Match "DefaultParameterSetName"
        }
        
        It "Should include SupportsShouldProcess for Advanced" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Set-TestData" -Complexity Advanced
            
            # Assert
            $result | Should -Match "SupportsShouldProcess"
        }
    }
    
    Context "When handling function naming" {
        It "Should preserve exact function name" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Invoke-ComplexOperation" -Complexity Standard
            
            # Assert
            $result | Should -Match "function Invoke-ComplexOperation"
        }
        
        It "Should handle function names with numbers" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-Data2" -Complexity Standard
            
            # Assert
            $result | Should -Match "function Get-Data2"
        }
    }
    
    Context "When validating output format" {
        It "Should return string type" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-Test" -Complexity Basic
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should start function block" {
            # Act
            $result = New-PstFunctionSignature -FunctionName "Get-Test" -Complexity Basic
            
            # Assert - function signature starts the function block
            $result | Should -Match "function Get-Test \{"
        }
    }
}
