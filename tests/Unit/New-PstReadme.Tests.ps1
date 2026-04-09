# Import the module at file scope (before discovery) to make InModuleScope work
$ModulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates"
Import-Module $ModulePath -Force

# Use InModuleScope to access private functions directly from the module's scope
# This ensures all private functions (including helpers) are accessible
InModuleScope 'MyPowerShellTemplates' {

Describe "New-PstReadme" -Tag 'Unit' {
    Context "When generating Basic complexity README" {
        It "Should generate README content" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Basic

            # Assert
            $result | Should -Not -BeNullOrEmpty
            $result | Should -Match "# TestModule"
        }

        It "Should include required sections" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Basic

            # Assert
            $result | Should -Match "## Description"
            $result | Should -Match "## Installation"
            $result | Should -Match "## Usage"
        }

        It "Should include module name in examples" {
            # Act
            $result = New-PstReadme -ModuleName "MyAwesomeModule" -Complexity Basic

            # Assert
            $result | Should -Match "MyAwesomeModule"
            $result | Should -Match "Import-Module"
        }

        It "Should use provided description" {
            # Arrange
            $description = "A module for testing purposes"

            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Basic -Description $description

            # Assert
            $result | Should -Match $description
        }
    }

    Context "When generating Standard complexity README" {
        It "Should include additional sections" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Standard

            # Assert
            $result | Should -Match "## Features"
            $result | Should -Match "## Examples"
            $result | Should -Match "## Contributing"
            $result | Should -Match "## Author"
            $result | Should -Match "## License"
        }

        It "Should include function documentation section" {
            # Arrange
            $functions = @("Get-Data", "Set-Data")

            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Standard -Functions $functions

            # Assert
            $result | Should -Match "Get-Data"
            $result | Should -Match "Set-Data"
        }

        It "Should include author information" {
            # Arrange
            $author = "TestAuthor"

            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Standard -Author $author

            # Assert
            $result | Should -Match $author
        }
    }

    Context "When generating Advanced complexity README" {
        It "Should include badges" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "Build Status"
            $result | Should -Match "img.shields.io"
            $result | Should -Match "badge"
        }

        It "Should include architecture section" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "## Architecture"
            $result | Should -Match "Public/"
            $result | Should -Match "Private/"
        }

        It "Should include development section" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "## Development"
            $result | Should -Match "## Testing"
            $result | Should -Match "Invoke-Pester"
        }

        It "Should include requirements section" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "## Requirements"
            $result | Should -Match "PowerShell"
            $result | Should -Match "Pester"
        }

        It "Should include changelog and roadmap" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "## Changelog"
            $result | Should -Match "## Roadmap"
        }

        It "Should use ProjectUri for badges if provided" {
            # Arrange
            $projectUri = "https://github.com/testorg/testmodule"

            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced -ProjectUri $projectUri

            # Assert
            $result | Should -Match "testorg/testmodule"
        }

        It "Should include CI/CD references" {
            # Act
            $result = New-PstReadme -ModuleName "TestModule" -Complexity Advanced

            # Assert
            $result | Should -Match "workflows"
            $result | Should -Match "codecov"
        }
    }

    Context "When using OutputPath parameter" {
        BeforeAll {
            $testOutputPath = Join-Path $TestDrive "DocsOutput"
            New-Item -Path $testOutputPath -ItemType Directory -Force | Out-Null
        }

        It "Should create README file at specified path" {
            # Act
            $result = New-PstReadme -ModuleName "OutputTestModule" -Complexity Basic -OutputPath $testOutputPath

            # Assert
            $result | Should -Be (Join-Path $testOutputPath "README.md")
            Test-Path $result | Should -BeTrue
        }

        It "Should create directory if it doesn't exist" {
            # Arrange
            $newPath = Join-Path $TestDrive "NewDocsDir"

            # Act
            $result = New-PstReadme -ModuleName "NewDirModule" -Complexity Basic -OutputPath $newPath

            # Assert
            Test-Path $result | Should -BeTrue
        }

        It "Should write correct content to file" {
            # Arrange
            $moduleName = "ContentTestModule"
            $outputPath = Join-Path $TestDrive "ContentTest"

            # Act
            $filePath = New-PstReadme -ModuleName $moduleName -Complexity Standard -OutputPath $outputPath
            $content = Get-Content -Path $filePath -Raw

            # Assert
            $content | Should -Match "# $moduleName"
            $content | Should -Match "## Description"
        }
    }

    Context "Parameter validation" {
        It "Should throw for invalid complexity" {
            { New-PstReadme -ModuleName "Test" -Complexity "Invalid" } | Should -Throw
        }

        It "Should have ModuleName as mandatory parameter" {
            $command = Get-Command New-PstReadme
            $param = $command.Parameters['ModuleName']
            $param.Attributes.Where({ $_ -is [System.Management.Automation.ParameterAttribute] }).Mandatory | Should -BeTrue
        }
    }
}

} # End InModuleScope
