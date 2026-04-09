BeforeAll {
    # Import module under test
    $modulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates"
    Import-Module $modulePath -Force

    # Isolate any file output to TestDrive to avoid touching repository files.
    $script:OriginalLocation = Get-Location
    Push-Location $TestDrive
    
    # Enable automation mode for testing to avoid prompts (if function exists)
    try {
        Set-PstAutomationMode -Enabled $true
    }
    catch {
        # Function might not exist, set global variable directly
        $Global:PstAutomationMode = $true
    }
    
    # Override the ConfirmPreference to avoid prompts
    $script:OriginalConfirmPreference = $ConfirmPreference
    $global:ConfirmPreference = 'None'
    
    # Set ErrorActionPreference to continue to avoid stopping on non-critical errors
    $script:OriginalErrorActionPreference = $ErrorActionPreference  
    $global:ErrorActionPreference = 'Continue'
}

AfterAll {
    Pop-Location

    # Restore original preferences and disable automation mode
    $global:ConfirmPreference = $script:OriginalConfirmPreference
    $global:ErrorActionPreference = $script:OriginalErrorActionPreference
    
    try {
        Set-PstAutomationMode -Enabled $false
    }
    catch {
        # Function might not exist, set global variable directly
        $Global:PstAutomationMode = $false
    }
}

Describe "New-PstFunction" {
    BeforeEach {
        # Clean up any test files
        Get-ChildItem -Path $TestDrive -Filter "Test*.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Get-ChildItem -Path $TestDrive -Filter "Get-*.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Get-ChildItem -Path $TestDrive -Filter "Set-*.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Get-ChildItem -Path $TestDrive -Filter "New-*.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    }
    
    Context "When testing parameter validation using reflection" {
        It "Should have mandatory Verb parameter with ValidateSet" {
            # Use reflection to verify parameter configuration
            $functionInfo = Get-Command New-PstFunction
            $verbParam = $functionInfo.Parameters['Verb']
            
            # Verify Verb parameter exists and is mandatory
            $verbParam | Should -Not -BeNullOrEmpty
            $verbMandatory = $verbParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Mandatory }
            $verbMandatory | Should -Contain $true -Because "Verb parameter should be mandatory"
            
            # Verify Verb has ValidateSet attribute with approved verbs
            $verbValidateSet = $verbParam.Attributes | Where-Object { $_ -is [ValidateSet] }
            $verbValidateSet | Should -Not -BeNullOrEmpty -Because "Verb should have ValidateSet attribute"
            
            # Check that some expected verbs are included
            $validVerbs = $verbValidateSet.ValidValues
            $validVerbs | Should -Contain "Get"
            $validVerbs | Should -Contain "Set" 
            $validVerbs | Should -Contain "New"
        }
        
        It "Should have mandatory Noun parameter with ValidatePattern" {
            # Use reflection to verify parameter configuration
            $functionInfo = Get-Command New-PstFunction
            $nounParam = $functionInfo.Parameters['Noun']
            
            # Verify Noun parameter exists and is mandatory  
            $nounParam | Should -Not -BeNullOrEmpty
            $nounMandatory = $nounParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Mandatory }
            $nounMandatory | Should -Contain $true -Because "Noun parameter should be mandatory"
            
            # Verify Noun has ValidatePattern attribute
            $nounValidatePattern = $nounParam.Attributes | Where-Object { $_ -is [ValidatePattern] }
            $nounValidatePattern | Should -Not -BeNullOrEmpty -Because "Noun should have ValidatePattern attribute"
        }
        
        It "Should have proper parameter positions" {
            $functionInfo = Get-Command New-PstFunction
            
            # Check parameter positions
            $verbParam = $functionInfo.Parameters['Verb']
            $verbPosition = $verbParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Position }
            $verbPosition | Should -Contain 0 -Because "Verb should be position 0"
            
            $nounParam = $functionInfo.Parameters['Noun'] 
            $nounPosition = $nounParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Position }
            $nounPosition | Should -Contain 1 -Because "Noun should be position 1"
        }
        
        It "Should have CmdletBinding attribute" {
            $functionInfo = Get-Command New-PstFunction
            $functionInfo.CmdletBinding | Should -Be $true -Because "Function should use CmdletBinding"
        }
    }
    
    Context "When testing parameter validation behavior" {
        It "Should throw validation error for invalid verb" {
            # This test validates the ValidateSet attribute works
            { New-PstFunction -Verb "InvalidVerb" -Noun "ValidNoun" -ErrorAction Stop } | Should -Throw -Because "Invalid verb should be rejected"
        }
        
        It "Should throw validation error for invalid noun pattern" {
            # This test validates the ValidatePattern attribute works
            { New-PstFunction -Verb "Get" -Noun "123Invalid" -ErrorAction Stop } | Should -Throw -Because "Invalid noun pattern should be rejected"
            { New-PstFunction -Verb "Get" -Noun "Invalid-Name" -ErrorAction Stop } | Should -Throw -Because "Hyphens in noun should be rejected"
            { New-PstFunction -Verb "Get" -Noun "Invalid Space" -ErrorAction Stop } | Should -Throw -Because "Spaces in noun should be rejected"
        }
    }
}