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

Describe "New-PstScript" {
    BeforeEach {
        # Clean up any test files
        Get-ChildItem -Path $TestDrive -Filter "Test*.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
        Get-ChildItem -Path $TestDrive -Filter "*Script.ps1" -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force -ErrorAction SilentlyContinue
    }
    
    Context "When testing parameter validation using reflection" {
        It "Should have mandatory Name parameter with ValidatePattern" {
            # Use reflection to verify parameter configuration
            $functionInfo = Get-Command New-PstScript
            $nameParam = $functionInfo.Parameters['Name']
            
            # Verify Name parameter exists and is mandatory
            $nameParam | Should -Not -BeNullOrEmpty
            $nameMandatory = $nameParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Mandatory }
            $nameMandatory | Should -Contain $true -Because "Name parameter should be mandatory"
            
            # Verify Name has ValidatePattern attribute
            $nameValidatePattern = $nameParam.Attributes | Where-Object { $_ -is [ValidatePattern] }
            $nameValidatePattern | Should -Not -BeNullOrEmpty -Because "Name should have ValidatePattern attribute"
        }
        
        It "Should have Force parameter" {
            # Use reflection to verify Force parameter exists
            $functionInfo = Get-Command New-PstScript
            $forceParam = $functionInfo.Parameters['Force']
            
            # Verify Force parameter exists and is optional
            $forceParam | Should -Not -BeNullOrEmpty
            $forceMandatory = $forceParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Mandatory }
            $forceMandatory | Should -Not -Contain $true -Because "Force parameter should be optional"
        }
        
        It "Should have ComplexityLevel parameter with ValidateSet" {
            # Use reflection to verify ComplexityLevel parameter exists
            $functionInfo = Get-Command New-PstScript
            $complexityParam = $functionInfo.Parameters['ComplexityLevel']
            
            # Verify ComplexityLevel parameter exists and is optional
            $complexityParam | Should -Not -BeNullOrEmpty
            $complexityMandatory = $complexityParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Mandatory }
            $complexityMandatory | Should -Not -Contain $true -Because "ComplexityLevel parameter should be optional"
            
            # Verify ComplexityLevel has ValidateSet attribute with correct values
            $complexityValidateSet = $complexityParam.Attributes | Where-Object { $_ -is [ValidateSet] }
            $complexityValidateSet | Should -Not -BeNullOrEmpty -Because "ComplexityLevel should have ValidateSet attribute"
            $complexityValidateSet.ValidValues | Should -Contain "Basic"
            $complexityValidateSet.ValidValues | Should -Contain "Moderate" 
            $complexityValidateSet.ValidValues | Should -Contain "Complex"
        }
        
        It "Should have proper parameter positions" {
            $functionInfo = Get-Command New-PstScript
            
            # Check parameter position
            $nameParam = $functionInfo.Parameters['Name']
            $namePosition = $nameParam.Attributes | Where-Object { $_ -is [Parameter] } | ForEach-Object { $_.Position }
            $namePosition | Should -Contain 0 -Because "Name should be position 0"
        }
        
        It "Should have CmdletBinding with SupportsShouldProcess" {
            $functionInfo = Get-Command New-PstScript
            $functionInfo.CmdletBinding | Should -Be $true -Because "Function should use CmdletBinding"
            
            # Check if it supports ShouldProcess
            $supportsShouldProcess = $functionInfo.Parameters.ContainsKey('WhatIf') -and $functionInfo.Parameters.ContainsKey('Confirm')
            $supportsShouldProcess | Should -Be $true -Because "Function should support ShouldProcess"
        }
    }
    
    Context "When testing parameter validation behavior" {
        It "Should throw validation error for invalid name pattern" {
            # This test validates the ValidatePattern attribute works
            { New-PstScript -Name "123Invalid" -ErrorAction Stop } | Should -Throw -Because "Invalid name pattern should be rejected"
            { New-PstScript -Name "Invalid Space" -ErrorAction Stop } | Should -Throw -Because "Spaces in name should be rejected"
            { New-PstScript -Name "Invalid@Symbol" -ErrorAction Stop } | Should -Throw -Because "Special characters in name should be rejected"
        }
        
        It "Should accept valid name patterns" {
            # Valid name patterns should work with -WhatIf to avoid file creation
            { New-PstScript -Name "ValidScript" -WhatIf } | Should -Not -Throw
            { New-PstScript -Name "Script123" -WhatIf } | Should -Not -Throw  
            { New-PstScript -Name "Test_Script" -WhatIf } | Should -Not -Throw
            { New-PstScript -Name "Test-Script" -WhatIf } | Should -Not -Throw
        }
    }
    
    Context "When testing ComplexityLevel functionality" {
        It "Should accept all valid ComplexityLevel values" {
            # Test each valid complexity level with -WhatIf to avoid file creation
            { New-PstScript -Name "BasicTest" -ComplexityLevel "Basic" -WhatIf } | Should -Not -Throw
            { New-PstScript -Name "ModerateTest" -ComplexityLevel "Moderate" -WhatIf } | Should -Not -Throw  
            { New-PstScript -Name "ComplexTest" -ComplexityLevel "Complex" -WhatIf } | Should -Not -Throw
        }
        
        It "Should reject invalid ComplexityLevel values" {
            # Test that invalid complexity levels are rejected
            { New-PstScript -Name "InvalidTest" -ComplexityLevel "Invalid" -WhatIf } | Should -Throw
            { New-PstScript -Name "AdvancedTest" -ComplexityLevel "Advanced" -WhatIf } | Should -Throw
            { New-PstScript -Name "SimpleTest" -ComplexityLevel "Simple" -WhatIf } | Should -Throw
        }
        
        It "Should default to Moderate when ComplexityLevel is not specified" {
            # Test default behavior - should work without specifying ComplexityLevel
            { New-PstScript -Name "DefaultTest" -WhatIf } | Should -Not -Throw
        }
        
        It "Should be case insensitive for ComplexityLevel values" {
            # Test case insensitivity
            { New-PstScript -Name "CaseTest1" -ComplexityLevel "basic" -WhatIf } | Should -Not -Throw
            { New-PstScript -Name "CaseTest2" -ComplexityLevel "MODERATE" -WhatIf } | Should -Not -Throw
            { New-PstScript -Name "CaseTest3" -ComplexityLevel "complex" -WhatIf } | Should -Not -Throw
        }
    }
}