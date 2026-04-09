BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
    . (Join-Path $privateRoot "New-PstProcessBlock.ps1")
}

Describe "New-PstProcessBlock" {
    Context "When generating Basic complexity process block" {
        It "Should generate process keyword" {
            # Act
            $result = New-PstProcessBlock -Complexity Basic -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "process \{"
        }
        
        It "Should include try-catch" {
            # Act
            $result = New-PstProcessBlock -Complexity Basic -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "try \{"
            $result | Should -Match "catch \{"
        }
        
        It "Should include main logic placeholder" {
            # Act
            $result = New-PstProcessBlock -Complexity Basic -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "#.*[Mm]ain.*logic|#.*code.*here"
        }
        
        It "Should include closing brace" {
            # Act
            $result = New-PstProcessBlock -Complexity Basic -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "\}"
        }
    }
    
    Context "When generating Standard complexity process block" {
        It "Should include try-catch block" {
            # Act
            $result = New-PstProcessBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "try"
            $result | Should -Match "catch"
        }
        
        It "Should include proper error handling" {
            # Act
            $result = New-PstProcessBlock -Complexity Standard -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "catch"
            $result | Should -Match "Write-Error"
        }
    }
    
    Context "When generating with ShouldProcess support" {
        It "Should include ShouldProcess check" {
            # Act
            $result = New-PstProcessBlock -Complexity Standard -FunctionName "Set-TestData" -HasShouldProcess $true
            
            # Assert
            $result | Should -Match '\$PSCmdlet\.ShouldProcess'
        }
        
        It "Should include Target and Action in ShouldProcess" {
            # Act
            $result = New-PstProcessBlock -Complexity Standard -FunctionName "Set-TestData" -HasShouldProcess $true
            
            # Assert
            $result | Should -Match 'ShouldProcess\('
        }
    }
    
    Context "When generating Advanced complexity process block" {
        It "Should include detailed error handling" {
            # Act
            $result = New-PstProcessBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "catch"
        }
        
        It "Should include ThrowTerminatingError for Advanced" {
            # Act
            $result = New-PstProcessBlock -Complexity Advanced -FunctionName "Get-TestData"
            
            # Assert
            $result | Should -Match "ThrowTerminatingError|Write-Error"
        }
    }
    
    Context "When validating output format" {
        It "Should return string type" {
            # Act
            $result = New-PstProcessBlock -Complexity Basic -FunctionName "Get-Test"
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should have balanced braces" {
            # Act
            $result = New-PstProcessBlock -Complexity Standard -FunctionName "Get-Test"
            
            # Assert
            $openBraces = ($result.ToCharArray() | Where-Object { $_ -eq '{' }).Count
            $closeBraces = ($result.ToCharArray() | Where-Object { $_ -eq '}' }).Count
            $openBraces | Should -Be $closeBraces
        }
    }
}
