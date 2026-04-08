# Import the module at file scope (before discovery) to make InModuleScope work
$ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates"
Import-Module $ModulePath -Force

# Use InModuleScope to access private functions directly from the module's scope
# This ensures all private functions (including helpers) are accessible
InModuleScope 'MyPowerShellTemplates' {

Describe "New-PstTestFile" -Tag 'Unit' {
    Context "When generating Basic complexity tests" {
        It "Should generate test content for a function" {
            # Act
            $result = New-PstTestFile -Name "Get-TestData" -Type Function -Complexity Basic

            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "Describe `"Get-TestData`""
            $result | Should -Match "BeforeAll"
            $result | Should -Match "Context"
        }

        It "Should include parameter validation tests when parameters provided" {
            # Arrange
            $params = @(
                @{ Name = "UserId"; Mandatory = $true }
            )

            # Act
            $result = New-PstTestFile -Name "Get-User" -Type Function -Complexity Basic -Parameters $params

            # Assert
            $result | Should -Match "UserId"
            $result | Should -Match "Should -Throw"
        }

        It "Should generate test content for a script" {
            # Act
            $result = New-PstTestFile -Name "DataProcessor" -Type Script -Complexity Basic

            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "Describe `"DataProcessor`""
            $result | Should -Match "ScriptPath"
        }

        It "Should generate test content for a module" {
            # Act
            $result = New-PstTestFile -Name "MyModule" -Type Module -Complexity Basic

            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "Import-Module"
            $result | Should -Match "AfterAll"
            $result | Should -Match "Remove-Module"
        }
    }

    Context "When generating Standard complexity tests" {
        It "Should include multiple Context blocks" {
            # Act
            $result = New-PstTestFile -Name "Set-Config" -Type Function -Complexity Standard

            # Assert
            $result | Should -Match "Context `"When valid input is provided`""
            $result | Should -Match "Context `"When invalid input is provided`""
            $result | Should -Match "Context `"Edge cases`""
            $result | Should -Match "Context `"Pipeline input`""
            $result | Should -Match "Context `"ShouldProcess support`""
        }

        It "Should include pipeline tests for functions" {
            # Act
            $result = New-PstTestFile -Name "Get-Data" -Type Function -Complexity Standard

            # Assert
            $result | Should -Match "Should accept pipeline input"
        }

        It "Should include ShouldProcess tests" {
            # Act
            $result = New-PstTestFile -Name "Set-Data" -Type Function -Complexity Standard

            # Assert
            $result | Should -Match "-WhatIf"
            $result | Should -Match "-Confirm"
        }
    }

    Context "When generating Advanced complexity tests" {
        It "Should include comprehensive test contexts" {
            # Act
            $result = New-PstTestFile -Name "Invoke-Process" -Type Function -Complexity Advanced

            # Assert
            $result | Should -Match "Context `"Mock integration`""
            $result | Should -Match "Context `"Performance`""
            $result | Should -Match "Context `"Security`""
            $result | Should -Match "Context `"Parameter sets`""
        }

        It "Should include performance tests" {
            # Act
            $result = New-PstTestFile -Name "Get-FastData" -Type Function -Complexity Advanced

            # Assert
            $result | Should -Match "Measure-Command"
            $result | Should -Match "Should -BeLessThan"
        }

        It "Should include mock setup" {
            # Act
            $result = New-PstTestFile -Name "Get-MockedData" -Type Function -Complexity Advanced

            # Assert
            $result | Should -Match "Mock Write-Verbose"
            $result | Should -Match "Should -Invoke"
        }

        It "Should include BeforeEach for test isolation" {
            # Act
            $result = New-PstTestFile -Name "Test-Isolation" -Type Function -Complexity Advanced

            # Assert
            $result | Should -Match "BeforeEach"
        }

        It "Should include code coverage target comment" {
            # Act
            $result = New-PstTestFile -Name "Get-Coverage" -Type Function -Complexity Advanced

            # Assert
            $result | Should -Match "90%"
            $result | Should -Match "CodeCoverage"
        }
    }

    Context "When using OutputPath parameter" {
        BeforeAll {
            $testOutputPath = Join-Path $TestDrive "TestOutput"
            New-Item -Path $testOutputPath -ItemType Directory -Force | Out-Null
        }

        It "Should create test file at specified path" {
            # Act
            $result = New-PstTestFile -Name "Get-OutputTest" -Type Function -Complexity Basic -OutputPath $testOutputPath

            # Assert
            $result | Should -Be (Join-Path $testOutputPath "Get-OutputTest.Tests.ps1")
            Test-Path $result | Should -BeTrue
        }

        It "Should create directory if it doesn't exist" {
            # Arrange
            $newPath = Join-Path $TestDrive "NewDir"

            # Act
            $result = New-PstTestFile -Name "Get-NewDirTest" -Type Function -Complexity Basic -OutputPath $newPath

            # Assert
            Test-Path $result | Should -BeTrue
        }
    }
}

} # End InModuleScope