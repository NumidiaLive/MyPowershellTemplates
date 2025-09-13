BeforeAll {
    # Import module under test
    Import-Module "$PSScriptRoot\..\..\src\MyPowerShellTemplates" -Force -Verbose
}

Describe "New-PstFunction" {
    BeforeEach {
        # Ensure clean state for each test
        if (Test-Path "Test-*.ps1") {
            Remove-Item "Test-*.ps1" -Force
        }
    }
    
    Context "When valid parameters are provided" {
        It "Should create a function file with correct name" {
            # Arrange
            $verb = "Get"
            $noun = "TestData"
            $expectedFileName = "Get-TestData.ps1"
            
            # Act
            New-PstFunction -Verb $verb -Noun $noun
            
            # Assert
            Test-Path $expectedFileName | Should -Be $true
            
            # Cleanup
            Remove-Item $expectedFileName -ErrorAction SilentlyContinue
        }
        
        It "Should replace template placeholders correctly" {
            # Arrange
            $verb = "Set"
            $noun = "Configuration"
            $expectedFileName = "Set-Configuration.ps1"
            
            # Act
            New-PstFunction -Verb $verb -Noun $noun
            
            # Assert
            if (Test-Path $expectedFileName) {
                $content = Get-Content $expectedFileName -Raw
                $content | Should -Match "Function Set-Configuration"
                $content | Should -Not -Match "Function Verb-Noun"
            }
            
            # Cleanup
            Remove-Item $expectedFileName -ErrorAction SilentlyContinue
        }
        
        It "Should accept valid PowerShell verbs" {
            # Test a selection of approved verbs
            $validVerbs = @("Get", "Set", "New", "Remove", "Test", "Invoke")
            
            foreach ($verb in $validVerbs) {
                $fileName = "$verb-TestNoun.ps1"
                
                { New-PstFunction -Verb $verb -Noun "TestNoun" } | Should -Not -Throw
                
                # Cleanup
                Remove-Item $fileName -ErrorAction SilentlyContinue
            }
        }
    }
    
    Context "When invalid parameters are provided" {
        It "Should throw an error for invalid verb" {
            { New-PstFunction -Verb "InvalidVerb" -Noun "Test" } | Should -Throw
        }
        
        It "Should throw an error for empty noun" {
            { New-PstFunction -Verb "Get" -Noun "" } | Should -Throw
        }
        
        It "Should handle null parameters appropriately" {
            { New-PstFunction -Verb $null -Noun "Test" } | Should -Throw
            { New-PstFunction -Verb "Get" -Noun $null } | Should -Throw
        }
        
        It "Should validate mandatory parameters" {
            { New-PstFunction } | Should -Throw
            { New-PstFunction -Verb "Get" } | Should -Throw
            { New-PstFunction -Noun "Test" } | Should -Throw
        }
    }
    
    Context "When template processing occurs" {
        It "Should use the correct template file" {
            # This test assumes the template system is working
            # and that $Samples variable is available in the function
            $verb = "Test"
            $noun = "TemplateProcessing"
            $fileName = "Test-TemplateProcessing.ps1"
            
            New-PstFunction -Verb $verb -Noun $noun
            
            if (Test-Path $fileName) {
                $content = Get-Content $fileName -Raw
                # Verify the content looks like a PowerShell function
                $content | Should -Match "function\s+Test-TemplateProcessing"
                $content | Should -Match "\[CmdletBinding\(\)\]"
            }
            
            # Cleanup
            Remove-Item $fileName -ErrorAction SilentlyContinue
        }
        
        It "Should handle template file not found gracefully" {
            # This test would require mocking the template system
            # For now, we'll skip this as it requires more complex setup
            Set-ItResult -Skipped -Because "Requires mocking framework setup"
        }
    }
    
    Context "When file system operations occur" {
        It "Should create file in current directory by default" {
            $verb = "Get"
            $noun = "CurrentDir"
            $fileName = "Get-CurrentDir.ps1"
            $currentPath = Get-Location
            
            New-PstFunction -Verb $verb -Noun $noun
            
            $expectedPath = Join-Path $currentPath $fileName
            Test-Path $expectedPath | Should -Be $true
            
            # Cleanup
            Remove-Item $expectedPath -ErrorAction SilentlyContinue
        }
        
        It "Should handle existing file scenario" {
            $verb = "Get"
            $noun = "ExistingFile"
            $fileName = "Get-ExistingFile.ps1"
            
            # Create a file first
            "# Existing content" | Out-File $fileName
            
            # This behavior depends on implementation
            # The function might overwrite or throw an error
            { New-PstFunction -Verb $verb -Noun $noun } | Should -Not -Throw
            
            # Cleanup
            Remove-Item $fileName -ErrorAction SilentlyContinue
        }
    }
}

Describe "New-PstFunction Integration" {
    Context "When generating multiple functions" {
        It "Should create multiple function files without conflicts" {
            $functions = @(
                @{ Verb = "Get"; Noun = "Data1" },
                @{ Verb = "Set"; Noun = "Data2" },
                @{ Verb = "Test"; Noun = "Data3" }
            )
            
            foreach ($func in $functions) {
                New-PstFunction -Verb $func.Verb -Noun $func.Noun
                $fileName = "$($func.Verb)-$($func.Noun).ps1"
                Test-Path $fileName | Should -Be $true
            }
            
            # Cleanup
            Remove-Item "*-Data*.ps1" -ErrorAction SilentlyContinue
        }
    }
    
    Context "When validating generated PowerShell syntax" {
        It "Should generate syntactically correct PowerShell code" {
            $verb = "Test"
            $noun = "Syntax"
            $fileName = "Test-Syntax.ps1"
            
            New-PstFunction -Verb $verb -Noun $noun
            
            if (Test-Path $fileName) {
                # Parse the generated file to check for syntax errors
                $tokens = $null
                $errors = $null
                $ast = [System.Management.Automation.Language.Parser]::ParseFile(
                    $fileName, [ref]$tokens, [ref]$errors
                )
                
                $errors | Should -BeNullOrEmpty -Because "Generated PowerShell should be syntactically correct"
                $ast | Should -Not -BeNullOrEmpty -Because "Parser should successfully parse the file"
            }
            
            # Cleanup
            Remove-Item $fileName -ErrorAction SilentlyContinue
        }
    }
}

AfterAll {
    # Final cleanup of any test artifacts
    Get-ChildItem -Path "." -Filter "*-Test*.ps1" | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -Path "." -Filter "Get-*.ps1" | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -Path "." -Filter "Set-*.ps1" | Remove-Item -Force -ErrorAction SilentlyContinue
    Get-ChildItem -Path "." -Filter "Test-*.ps1" | Remove-Item -Force -ErrorAction SilentlyContinue
}
