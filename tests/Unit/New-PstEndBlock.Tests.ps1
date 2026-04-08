BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
    . (Join-Path $privateRoot "New-PstEndBlock.ps1")
}

Describe "New-PstEndBlock" {
    Context "When generating Standard complexity end block" {
        It "Should generate end keyword" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "end \{"
        }
        
        It "Should include Write-Debug with function name" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Write-Debug"
            $result | Should -Match "End"
        }
        
        It "Should include cleanup comment" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "#.*[Cc]leanup"
        }
        
        It "Should include closing brace" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "\}"
        }
    }
    
    Context "When generating Advanced complexity end block" {
        It "Should include Write-Debug" {
            # Act
            $result = New-PstEndBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Write-Debug"
        }
        
        It "Should include timestamp in debug message" {
            # Act
            $result = New-PstEndBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "Get-Date"
        }
        
        It "Should include MyInvocation reference" {
            # Act
            $result = New-PstEndBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "MyInvocation\.MyCommand\.Name"
        }
    }
    
    Context "When handling different function names" {
        It "Should work with any function name" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Invoke-CustomProcess"
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "end \{"
        }
    }
    
    Context "When validating output format" {
        It "Should return string type" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-Test"
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should have balanced braces" {
            # Act
            $result = New-PstEndBlock -Complexity Standard -FunctionName "Get-Test"
            
            # Assert
            $openBraces = ($result.ToCharArray() | Where-Object { $_ -eq '{' }).Count
            $closeBraces = ($result.ToCharArray() | Where-Object { $_ -eq '}' }).Count
            $openBraces | Should -Be $closeBraces
        }
    }
}
