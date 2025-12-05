BeforeAll {
    # Import all required functions
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\Get-PstComplexitySchema.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\Get-PstComplexityFeatures.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\ConvertTo-PstParameterDefinition.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\Get-PstApprovedVerb.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstCommentBasedHelp.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstParameterBlock.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstFunctionSignature.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstBeginBlock.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstProcessBlock.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstEndBlock.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstScriptContent.ps1
    . $PSScriptRoot\..\..\src\MyPowerShellTemplates\Private\New-PstGeneratedCode.ps1
}

Describe "New-PstGeneratedCode" {
    Context "When generating Basic Function" {
        It "Should generate valid PowerShell function code" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Basic
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "function Get-TestData"
        }
        
        It "Should include comment-based help" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Basic
            
            # Assert
            $result | Should -Match "<#"
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "#>"
        }
        
        It "Should include process block" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Basic
            
            # Assert
            $result | Should -Match "process \{"
        }
        
        It "Should have balanced braces" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Basic
            
            # Assert
            $openBraces = ($result.ToCharArray() | Where-Object { $_ -eq '{' }).Count
            $closeBraces = ($result.ToCharArray() | Where-Object { $_ -eq '}' }).Count
            $openBraces | Should -Be $closeBraces
        }
    }
    
    Context "When generating Standard Function" {
        It "Should include CmdletBinding" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard
            
            # Assert
            $result | Should -Match "\[CmdletBinding"
        }
        
        It "Should include begin block" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard
            
            # Assert
            $result | Should -Match "begin \{"
        }
        
        It "Should include end block" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard
            
            # Assert
            $result | Should -Match "end \{"
        }
        
        It "Should include Notes section" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard
            
            # Assert
            $result | Should -Match "\.NOTES"
        }
    }
    
    Context "When generating Advanced Function" {
        It "Should include DefaultParameterSetName" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Advanced
            
            # Assert
            $result | Should -Match "DefaultParameterSetName"
        }
        
        It "Should include INPUTS section" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Advanced
            
            # Assert
            $result | Should -Match "\.INPUTS"
        }
        
        It "Should include OUTPUTS section" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Advanced
            
            # Assert
            $result | Should -Match "\.OUTPUTS"
        }
    }
    
    Context "When generating Function with parameters" {
        It "Should include string parameters" {
            # Arrange
            $params = @("UserName", "Path")
            
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Parameters $params
            
            # Assert
            $result | Should -Match '\$UserName'
            $result | Should -Match '\$Path'
        }
        
        It "Should include typed parameters" {
            # Arrange
            $params = @(
                @{ Name = "Count"; Type = "int" },
                @{ Name = "Path"; Type = "string"; Mandatory = $true }
            )
            
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Parameters $params
            
            # Assert
            $result | Should -Match "\[int\]"
            $result | Should -Match '\$Count'
            $result | Should -Match '\$Path'
        }
        
        It "Should document parameters in help" {
            # Arrange
            $params = @("UserName")
            
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Parameters $params
            
            # Assert
            $result | Should -Match "\.PARAMETER UserName"
        }
    }
    
    Context "When generating Script" {
        It "Should delegate to New-PstScriptContent" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Deploy-Application" -Type Script -Complexity Standard
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Not -Match "function Deploy-Application"  # Scripts don't have function wrapper
            $result | Should -Match "#Requires"
        }
        
        It "Should generate Basic script" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Simple-Script" -Type Script -Complexity Basic
            
            # Assert
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "try \{"
        }
        
        It "Should generate Advanced script" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Enterprise-Script" -Type Script -Complexity Advanced
            
            # Assert
            $result | Should -Match "#Requires -RunAsAdministrator"
            $result | Should -Match "Write-Log"
        }
    }
    
    Context "When handling Synopsis and Description" {
        It "Should include custom Synopsis" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Synopsis "Gets test data from source"
            
            # Assert
            $result | Should -Match "Gets test data from source"
        }
        
        It "Should include custom Description" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Description "Detailed description here"
            
            # Assert
            $result | Should -Match "Detailed description"
        }
    }
    
    Context "When handling Examples" {
        It "Should include custom examples" {
            # Arrange
            $examples = @("Get-TestData -Path C:\Temp", "Get-TestData -Verbose")
            
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard -Examples $examples
            
            # Assert
            $result | Should -Match "Get-TestData -Path C:\\Temp"
        }
    }
    
    Context "When validating verb" {
        It "Should warn for unapproved verb" {
            # Act & Assert - Should complete without error but may show warning
            { New-PstGeneratedCode -FunctionName "Create-TestData" -Type Function -Complexity Basic } | Should -Not -Throw
        }
    }
    
    Context "When validating output" {
        It "Should return string type" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-Test" -Type Function -Complexity Basic
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should generate syntactically valid PowerShell" {
            # Act
            $result = New-PstGeneratedCode -FunctionName "Get-TestData" -Type Function -Complexity Standard
            
            # Assert - Try to parse as script block
            { [scriptblock]::Create($result) } | Should -Not -Throw
        }
    }
}
