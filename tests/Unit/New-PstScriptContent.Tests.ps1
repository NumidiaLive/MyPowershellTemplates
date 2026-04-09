BeforeAll {
    # Import the function
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "New-PstScriptContent.ps1")
}

Describe "New-PstScriptContent" {
    Context "When generating Basic script" {
        It "Should generate comment-based help" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Basic
            
            # Assert
            $result | Should -Match "<#"
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "#>"
        }
        
        It "Should NOT include #Requires for Basic" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Basic
            
            # Assert
            $result | Should -Not -Match "#Requires"
        }
        
        It "Should include try-catch" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Basic
            
            # Assert
            $result | Should -Match "try \{"
            $result | Should -Match "catch \{"
        }
        
        It "Should include Write-Output for success" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Basic
            
            # Assert
            $result | Should -Match "Write-Output"
        }
    }
    
    Context "When generating Standard script" {
        It "Should include #Requires" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "#Requires -Version 5\.1"
        }
        
        It "Should include CmdletBinding" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "\[CmdletBinding\(SupportsShouldProcess\)\]"
        }
        
        It "Should include param block" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "param \("
        }
        
        It "Should include ErrorActionPreference" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match 'ErrorActionPreference.*=.*"Stop"'
        }
        
        It "Should include regions" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "#region"
            $result | Should -Match "#endregion"
        }
        
        It "Should include ShouldProcess" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match '\$PSCmdlet\.ShouldProcess'
        }
        
        It "Should include Notes section" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "\.NOTES"
            $result | Should -Match "Version:"
            $result | Should -Match "Author:"
        }
        
        It "Should include finally block" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert
            $result | Should -Match "finally \{"
        }
    }
    
    Context "When generating Advanced script" {
        It "Should include #Requires -RunAsAdministrator" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "#Requires -RunAsAdministrator"
        }
        
        It "Should include transcript logging" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "Start-Transcript"
            $result | Should -Match "Stop-Transcript"
        }
        
        It "Should include Write-Log helper function" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "function Write-Log"
        }
        
        It "Should include progress tracking" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "Write-Progress"
        }
        
        It "Should include ConfirmImpact" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "ConfirmImpact\s*=\s*'Medium'"
        }
        
        It "Should include script-level variables" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match '\$script:ScriptName'
            $result | Should -Match '\$script:StartTime'
        }
        
        It "Should include LINK section" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "\.LINK"
        }
        
        It "Should include feature list in description" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Advanced
            
            # Assert
            $result | Should -Match "Comprehensive error handling"
            $result | Should -Match "Transcript logging"
        }
    }
    
    Context "When including parameters" {
        It "Should generate parameter documentation" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string" }
            )
            
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard -Parameters $params
            
            # Assert
            $result | Should -Match "\.PARAMETER Path"
        }
        
        It "Should include parameters in param block" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string" },
                @{ Name = "Force"; Type = "switch" }
            )
            
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard -Parameters $params
            
            # Assert
            $result | Should -Match '\$Path'
            $result | Should -Match '\$Force'
        }
    }
    
    Context "When customizing content" {
        It "Should include custom Synopsis" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard -Synopsis "Custom synopsis text"
            
            # Assert
            $result | Should -Match "Custom synopsis text"
        }
        
        It "Should include custom Author" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard -Author "John Doe"
            
            # Assert
            $result | Should -Match "Author:.*John Doe"
        }
        
        It "Should include custom Notes" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard -Notes "Custom note here"
            
            # Assert
            $result | Should -Match "Custom note here"
        }
    }
    
    Context "When validating output" {
        It "Should return string type" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Basic
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should generate syntactically valid PowerShell" {
            # Act
            $result = New-PstScriptContent -ScriptName "Test-Script" -Complexity Standard
            
            # Assert - Try to parse as script block
            { [scriptblock]::Create($result) } | Should -Not -Throw
        }
    }
}
