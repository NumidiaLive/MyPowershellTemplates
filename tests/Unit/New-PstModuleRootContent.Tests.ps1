BeforeAll {
    # Import the function
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "New-PstModuleRootContent.ps1")
}

Describe "New-PstModuleRootContent" {
    Context "When generating Basic module root" {
        It "Should include #Requires" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -Match "#Requires -Version 5\.1"
        }
        
        It "Should include module comment" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -Match "# TestModule Module"
        }
        
        It "Should dot-source private functions" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -Match '\$PrivatePath'
            $result | Should -Match 'Join-Path.*"Private"'
        }
        
        It "Should dot-source public functions" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -Match '\$PublicPath'
            $result | Should -Match 'Join-Path.*"Public"'
        }
        
        It "Should export functions" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -Match "Export-ModuleMember"
        }
    }
    
    Context "When generating Standard module root" {
        It "Should include comment-based help" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            $result | Should -Match "<#"
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "#>"
        }
        
        It "Should set ErrorActionPreference" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            $result | Should -Match 'ErrorActionPreference.*=.*"Stop"'
        }
        
        It "Should include error handling for function loading" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            $result | Should -Match "try \{"
            $result | Should -Match "catch \{"
        }
        
        It "Should include Write-Verbose for loading" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            $result | Should -Match "Write-Verbose"
        }
        
        It "Should track functions to export" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            $result | Should -Match '\$FunctionsToExport'
        }
        
        It "Should include module name in description" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "MyAwesomeModule" -Complexity Standard
            
            # Assert
            $result | Should -Match "MyAwesomeModule"
        }
    }
    
    Context "When generating Advanced module root" {
        It "Should include module variables section" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "#region Module Variables"
            $result | Should -Match '\$script:ModuleName'
        }
        
        It "Should include dependency checks" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "#region Dependency Checks"
            $result | Should -Match '\$RequiredModules'
        }
        
        It "Should include function loading region" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "#region Function Loading"
        }
        
        It "Should include Import-ModuleFunction helper" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "function Import-ModuleFunction"
        }
        
        It "Should include module cleanup on removal" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "#region Module Cleanup"
            $result | Should -Match "OnRemove"
        }
        
        It "Should track loaded functions" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match '\$script:LoadedFunctions'
        }
        
        It "Should include performance logging" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match '\$script:LoadStartTime'
            $result | Should -Match 'loadDuration|TotalMilliseconds'
        }
        
        It "Should include Resources path" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match '\$ResourcesPath'
        }
        
        It "Should set module name correctly" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "MyCustomModule" -Complexity Advanced
            
            # Assert
            $result | Should -Match "\`$script:ModuleName = 'MyCustomModule'"
        }
    }
    
    Context "When validating output" {
        It "Should return string type" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            $result | Should -BeOfType [string]
        }
        
        It "Should generate syntactically valid PowerShell for Basic" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Basic
            
            # Assert
            { [scriptblock]::Create($result) } | Should -Not -Throw
        }
        
        It "Should generate syntactically valid PowerShell for Standard" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Standard
            
            # Assert
            { [scriptblock]::Create($result) } | Should -Not -Throw
        }
        
        It "Should generate syntactically valid PowerShell for Advanced" {
            # Act
            $result = New-PstModuleRootContent -ModuleName "TestModule" -Complexity Advanced
            
            # Assert
            { [scriptblock]::Create($result) } | Should -Not -Throw
        }
    }
}
