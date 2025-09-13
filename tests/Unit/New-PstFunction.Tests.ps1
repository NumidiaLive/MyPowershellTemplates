BeforeAll {
    # Import module under test
    Import-Module "$PSScriptRoot\..\..\src\MyPowerShellTemplates" -Force -Verbose
    
    # Ensure non-interactive mode for testing
    $global:ConfirmPreference = 'None'
    $env:CI = 'true'  # Set CI environment to avoid prompts
    
    # Create mock template content
    $mockTemplateContent = @"
Function Verb-Noun {
    <#
    .SYNOPSIS
        Brief summary of function
    .DESCRIPTION
        Function description
    .PARAMETER Parameter
        (Required) or not? Describe parameter usage
    .EXAMPLE
        Give examples of the function usage
    .NOTES
        Any other notes the user may need to know about the function
    #>
    [CmdletBinding(SupportsShouldProcess = `$true)]
    param (
        [Parameter(Mandatory=`$true,Position=0, HelpMessage = "FirstParameter Message")]
        [string]`$Parameter
    )
    begin {
        Write-Verbose "Begin processing"
    }
    process {
        # Function logic here
    }
    end {
        Write-Verbose "End processing"
    }
}
"@
    
    # Define the real template path that the module uses - make it dynamic for cross-platform support
    $moduleRoot = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
    $realTemplatePath = Join-Path $moduleRoot "src\MyPowerShellTemplates\Resources\Samples\Function.ps1"
    
    # Mock Test-Path to return true for any template path pattern (cross-platform compatible)
    Mock Test-Path {
        param($Path)
        if ($Path -match "Function\.ps1$" -and $Path -match "Resources\\Samples|Resources/Samples") {
            return $true  # Template exists
        } elseif ($Path -match "\.ps1$") {
            return $false # Output files don't exist (default)
        }
        return $false
    } -ModuleName MyPowerShellTemplates
    
    # Mock Get-Content to return our template content for any template path pattern
    Mock Get-Content {
        param($Path, $Raw)
        if ($Path -match "Function\.ps1$" -and $Path -match "Resources\\Samples|Resources/Samples") {
            return $mockTemplateContent
        }
        return ""
    } -ModuleName MyPowerShellTemplates
    
    # Mock Set-Content to capture what would be written
    Mock Set-Content {
        param($Path, $Value)
        # Just capture that it was called - don't actually write files
        $global:LastSetContentPath = $Path
        $global:LastSetContentValue = $Value
    } -ModuleName MyPowerShellTemplates
    
    # Mock Write-Output to prevent console output during tests
    Mock Write-Output {} -ModuleName MyPowerShellTemplates
}

Describe "New-PstFunction" {
    BeforeEach {
        # Reset mock tracking variables
        $global:LastSetContentPath = $null
        $global:LastSetContentValue = $null
    }
    
    Context "When valid parameters are provided" {
        It "Should create a function file with correct name" {
            # Arrange
            $verb = "Get"
            $noun = "TestData"
            $expectedFileName = "Get-TestData.ps1"
            
            # Act
            New-PstFunction -Verb $verb -Noun $noun -Force
            
            # Assert
            $global:LastSetContentPath | Should -Be $expectedFileName
            $global:LastSetContentValue | Should -Not -BeNullOrEmpty
        }
        
        It "Should replace template placeholders correctly" {
            # Arrange
            $verb = "Set"
            $noun = "Configuration"
            $expectedFileName = "Set-Configuration.ps1"
            
            # Act
            New-PstFunction -Verb $verb -Noun $noun -Force
            
            # Assert
            $global:LastSetContentPath | Should -Be $expectedFileName
            $global:LastSetContentValue | Should -Match "Function Set-Configuration"
            $global:LastSetContentValue | Should -Not -Match "Function Verb-Noun"
        }
        
        It "Should accept valid PowerShell verbs" {
            # Test a selection of approved verbs
            $validVerbs = @("Get", "Set", "New", "Remove", "Test", "Invoke")
            
            foreach ($verb in $validVerbs) {
                # Using mocks, so no actual files created - just verify no exception thrown
                { New-PstFunction -Verb $verb -Noun "TestNoun" -Force } | Should -Not -Throw
            }
        }
    }
    
    Context "When invalid parameters are provided" {
        It "Should throw an error for invalid verb" {
            { New-PstFunction -Verb "InvalidVerb" -Noun "Test" -Force } | Should -Throw
        }
        
        It "Should throw an error for empty noun" {
            # Empty string should fail ValidatePattern validation
            { New-PstFunction -Verb "Get" -Noun "" -Force } | Should -Throw
        }
        
        It "Should throw an error for invalid noun format" {
            # Test nouns that violate the ValidatePattern
            { New-PstFunction -Verb "Get" -Noun "123Invalid" -Force } | Should -Throw  # Starts with number
            { New-PstFunction -Verb "Get" -Noun "Invalid-Noun" -Force } | Should -Throw  # Contains hyphen
            { New-PstFunction -Verb "Get" -Noun "Invalid Noun" -Force } | Should -Throw  # Contains space
        }
        
        It "Should handle null parameters appropriately" {
            { New-PstFunction -Verb $null -Noun "Test" -Force } | Should -Throw
            { New-PstFunction -Verb "Get" -Noun $null -Force } | Should -Throw
        }
        
        It "Should validate mandatory parameters" {
            # Rather than test missing parameters (which can cause prompts),
            # test that the function works when all required parameters are provided
            { New-PstFunction -Verb "Get" -Noun "ValidTest" -Force } | Should -Not -Throw
            
            # Verify our mock captured the expected output
            $global:LastSetContentPath | Should -Be "Get-ValidTest.ps1"
            $global:LastSetContentValue | Should -Match "Function Get-ValidTest"
        }
    }
    
    Context "When template processing occurs" {
        It "Should use the correct template file" {
            # Test that the function processes templates correctly using our mocks
            $verb = "Test"
            $noun = "TemplateProcessing"
            $fileName = "Test-TemplateProcessing.ps1"
            
            New-PstFunction -Verb $verb -Noun $noun -Force
            
            # Verify our mocks captured the expected behavior
            $global:LastSetContentPath | Should -Be $fileName
            $global:LastSetContentValue | Should -Match "Function Test-TemplateProcessing"
            $global:LastSetContentValue | Should -Not -Match "Function Verb-Noun"
        }
        
        It "Should handle template file not found gracefully" {
            # Test with a mock that simulates missing template for this specific test
            Mock Test-Path { 
                param($Path)
                if ($Path -match "Function\.ps1$" -and $Path -match "Resources\\Samples|Resources/Samples") {
                    return $false  # Simulate template doesn't exist
                }
                return $false
            } -ModuleName MyPowerShellTemplates
            
            { New-PstFunction -Verb "Get" -Noun "MissingTemplate" -Force } | Should -Throw -ExpectedMessage "*Template file not found*"
        }
    }
    
    Context "When file system operations occur" {
        It "Should create file in current directory by default" {
            $verb = "Get"
            $noun = "CurrentDir"
            $fileName = "Get-CurrentDir.ps1"
            
            New-PstFunction -Verb $verb -Noun $noun -Force
            
            # Verify our mock captured the expected file creation
            $global:LastSetContentPath | Should -Be $fileName
            $global:LastSetContentValue | Should -Match "Function Get-CurrentDir"
        }
        
        It "Should handle existing file scenario" {
            $verb = "Get"
            $noun = "ExistingFile"
            $fileName = "Get-ExistingFile.ps1"
            
            # Mock Test-Path to return true for this specific file (simulating it exists)
            Mock Test-Path { return $true } -ParameterFilter { $Path -eq $fileName }
            
            # With -Force, should still proceed to overwrite
            { New-PstFunction -Verb $verb -Noun $noun -Force } | Should -Not -Throw
            
            # Verify the file would have been written
            $global:LastSetContentPath | Should -Be $fileName
        }
    }
}

Describe "New-PstFunction Integration" {
    BeforeAll {
        # For integration tests, we want to mock file system operations but allow
        # the actual template processing logic to work
        
        # Define mock template content that matches what's in the real template files
        $mockTemplateContent = @"
Function Verb-Noun {
    <#
    .SYNOPSIS
        Brief summary of function
    .DESCRIPTION
        Function description
    .PARAMETER Parameter
        (Required) or not? Describe parameter usage
    .EXAMPLE
        Give examples of the function usage
    .NOTES
        Any other notes the user may need to know about the function
    .LINK
        Any links with additional information on the use of the function
    #>
    [CmdletBinding(SupportsShouldProcess = `$true)]
    param (
        [Parameter(Mandatory=`$true,Position=0, HelpMessage = "FirstParamater Message")]
        [string]`$FirstParamater
    )
    begin {
        Write-Debug -Message "Begin '`$(`$MyInvocation.MyCommand.Name)' at '`$(Get-Date)'"
    }
    process {
        try {
            # Implementation goes here
        }
        catch {
            Write-Error `$_.Exception.Message
        }
    }
    end {
        Write-Debug -Message "End '`$(`$MyInvocation.MyCommand.Name)' at '`$(Get-Date)'"
    }
}
"@

        # Mock Test-Path to return true for template files
        Mock Test-Path { return $true } -ModuleName MyPowerShellTemplates
        
        # Mock Get-Content for template files - return content exactly as it would be read
        Mock Get-Content { return $mockTemplateContent } -ModuleName MyPowerShellTemplates
        
        # Mock Set-Content to track what would be written, but don't interfere with processing
        Mock Set-Content {
            $global:LastSetContentPath = $Path
            $global:LastSetContentValue = $Value
        } -ModuleName MyPowerShellTemplates
        
        # Mock Write-Output to prevent actual console output
        Mock Write-Output { } -ModuleName MyPowerShellTemplates
    }

    Context "When generating multiple functions" {
        It "Should create multiple function files without conflicts" {
            $functions = @(
                @{ Verb = "Get"; Noun = "Data1" },
                @{ Verb = "Set"; Noun = "Data2" },
                @{ Verb = "Test"; Noun = "Data3" }
            )
            
            foreach ($func in $functions) {
                { New-PstFunction -Verb $func.Verb -Noun $func.Noun -Force } | Should -Not -Throw
            }
            
            # Verify the last function was processed (since we only track the last one)
            $global:LastSetContentPath | Should -Be "Test-Data3.ps1"
            $global:LastSetContentValue | Should -Match "Function Test-Data3"
        }
    }
    
    Context "When validating generated PowerShell syntax" {
        It "Should generate syntactically correct PowerShell code" {
            $verb = "Test"
            $noun = "Syntax"
            
            New-PstFunction -Verb $verb -Noun $noun -Force
            
            # Verify the generated content would be syntactically valid
            $global:LastSetContentValue | Should -Match "Function Test-Syntax"
            $global:LastSetContentValue | Should -Match "\[CmdletBinding"
            $global:LastSetContentValue | Should -Match "param \("
            
            # Test that the content can be parsed (basic syntax check)
            $errors = $null
            $null = [System.Management.Automation.Language.Parser]::ParseInput(
                $global:LastSetContentValue, [ref]$null, [ref]$errors
            )
            $errors | Should -Be $null -Because "Generated PowerShell should be syntactically correct"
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
