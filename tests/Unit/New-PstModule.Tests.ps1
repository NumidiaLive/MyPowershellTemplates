BeforeAll {
    # Import module under test
    Import-Module "$PSScriptRoot\..\..\src\MyPowerShellTemplates" -Force -Verbose
    
    # Ensure non-interactive mode for testing
    $global:ConfirmPreference = 'None'
    $env:CI = 'true'  # Set CI environment to avoid prompts
    
    # Create a temporary directory for testing
    $script:TestDrive = Join-Path $TestDrive "New-PstModuleTests"
    New-Item -Path $script:TestDrive -ItemType Directory -Force | Out-Null
    
    # Mock the $Samples hashtable that the function uses
    $script:MockSamples = @{
        "Module.zip" = "C:\MockPath\Module.zip"
    }
    
    # Mock template zip content - simulate what would be in the Module.zip
    $script:MockModuleContent = @{
        "Template.psm1" = "# Mock PSM1 content"
        "Template.psd1" = "# Mock PSD1 content"
    }
}

Describe "New-PstModule" {
    BeforeEach {
        # Create a clean test directory for each test
        $script:TestPath = Join-Path $script:TestDrive "TestModule$(Get-Random)"
        
        # Mock the global $Samples variable
        Mock -CommandName Get-Variable -ParameterFilter { $Name -eq 'Samples' } -MockWith {
            return @{ Value = $script:MockSamples }
        }
        
        # Mock Test-Path for the zip file
        Mock Test-Path -ParameterFilter { $Path -eq $script:MockSamples["Module.zip"] } -MockWith { $true }
        
        # Mock Expand-Archive
        Mock Expand-Archive -MockWith {
            param($Path, $DestinationPath)
            # Create mock files that would be extracted
            New-Item -Path "$DestinationPath\Template.psm1" -ItemType File -Force | Out-Null
            New-Item -Path "$DestinationPath\Template.psd1" -ItemType File -Force | Out-Null
            Set-Content -Path "$DestinationPath\Template.psm1" -Value $script:MockModuleContent["Template.psm1"]
            Set-Content -Path "$DestinationPath\Template.psd1" -Value $script:MockModuleContent["Template.psd1"]
        }
    }

    AfterEach {
        # Clean up test directory if it exists
        if (Test-Path $script:TestPath) {
            Remove-Item -Path $script:TestPath -Recurse -Force -ErrorAction SilentlyContinue
        }
    }

    Context "When valid parameters are provided" {
        It "Should create a new module in the specified path" {
            # Arrange
            $moduleName = Split-Path -Path $script:TestPath -Leaf
            
            # Act
            $result = New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue
            
            # Assert
            $script:TestPath | Should -Exist
            "$script:TestPath\$moduleName.psm1" | Should -Exist
            "$script:TestPath\$moduleName.psd1" | Should -Exist
        }

        It "Should rename template files to match module name" {
            # Arrange
            $moduleName = Split-Path -Path $script:TestPath -Leaf
            
            # Act
            New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue
            
            # Assert
            "$script:TestPath\$moduleName.psm1" | Should -Exist
            "$script:TestPath\$moduleName.psd1" | Should -Exist
            "$script:TestPath\Template.psm1" | Should -Not -Exist
            "$script:TestPath\Template.psd1" | Should -Not -Exist
        }

        It "Should create directory if it doesn't exist" {
            # Arrange - TestPath doesn't exist yet
            $script:TestPath | Should -Not -Exist
            
            # Act
            New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue
            
            # Assert
            $script:TestPath | Should -Exist
        }

        It "Should use current location when no path is specified" {
            # Arrange
            Push-Location $script:TestDrive
            $currentDir = Join-Path $script:TestDrive "CurrentDirTest"
            New-Item -Path $currentDir -ItemType Directory -Force | Out-Null
            Set-Location $currentDir
            
            try {
                # Act
                New-PstModule -InformationAction SilentlyContinue
                
                # Assert
                "$currentDir\CurrentDirTest.psm1" | Should -Exist
                "$currentDir\CurrentDirTest.psd1" | Should -Exist
            }
            finally {
                Pop-Location
                Remove-Item -Path $currentDir -Recurse -Force -ErrorAction SilentlyContinue
            }
        }
    }

    Context "When path validation fails" {
        It "Should throw error when path is empty string" {
            # Act & Assert
            { New-PstModule -Path "" } | Should -Throw "Path cannot be empty."
        }

        It "Should throw error when path contains existing files" {
            # Arrange
            New-Item -Path $script:TestPath -ItemType Directory -Force | Out-Null
            New-Item -Path "$script:TestPath\existing.txt" -ItemType File -Force | Out-Null
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath } | Should -Throw "*is not empty*"
        }

        It "Should allow empty directories" {
            # Arrange
            New-Item -Path $script:TestPath -ItemType Directory -Force | Out-Null
            # Directory exists but is empty
            
            # Act & Assert - should not throw
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue } | Should -Not -Throw
        }
    }

    Context "When template validation fails" {
        It "Should throw error when Module.zip is not found in Samples hashtable" {
            # Arrange
            Mock -CommandName Get-Variable -ParameterFilter { $Name -eq 'Samples' } -MockWith {
                return @{ Value = @{} }  # Empty hashtable
            }
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath } | Should -Throw "*Module.zip*not found*"
        }

        It "Should throw error when no psm1 file found in template" {
            # Arrange
            Mock Expand-Archive -MockWith {
                param($Path, $DestinationPath)
                # Create only psd1 file, no psm1
                New-Item -Path "$DestinationPath\Template.psd1" -ItemType File -Force | Out-Null
            }
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue } | Should -Throw "*No .psm1 file found*"
        }

        It "Should warn when no psd1 file found in template but continue processing" {
            # Arrange
            Mock Expand-Archive -MockWith {
                param($Path, $DestinationPath)
                # Create only psm1 file, no psd1
                New-Item -Path "$DestinationPath\Template.psm1" -ItemType File -Force | Out-Null
            }
            
            # Act & Assert - should not throw but should warn
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue -WarningAction SilentlyContinue } | Should -Not -Throw
        }
    }

    Context "When using ShouldProcess" {
        It "Should support WhatIf parameter" {
            # Act & Assert - should not throw
            { New-PstModule -Path $script:TestPath -WhatIf } | Should -Not -Throw
        }

        It "Should not create files when WhatIf is used" {
            # Act
            New-PstModule -Path $script:TestPath -WhatIf -InformationAction SilentlyContinue
            
            # Assert - directory might be created but template files should not
            $moduleName = Split-Path -Path $script:TestPath -Leaf
            "$script:TestPath\$moduleName.psm1" | Should -Not -Exist
            "$script:TestPath\$moduleName.psd1" | Should -Not -Exist
        }
    }

    Context "Error handling" {
        It "Should handle Expand-Archive errors gracefully" {
            # Arrange
            Mock Expand-Archive -MockWith {
                throw "Simulated archive error"
            }
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue -ErrorAction Stop } | Should -Throw
        }

        It "Should handle file rename errors gracefully" {
            # Arrange
            Mock Expand-Archive -MockWith {
                param($Path, $DestinationPath)
                New-Item -Path "$DestinationPath\Template.psm1" -ItemType File -Force | Out-Null
                New-Item -Path "$DestinationPath\Template.psd1" -ItemType File -Force | Out-Null
            }
            Mock Rename-Item -MockWith {
                throw "Simulated rename error"
            }
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue -ErrorAction Stop } | Should -Throw
        }
    }

    Context "Edge cases for empty directory check (Bug Fix)" {
        It "Should handle empty directory without throwing Count property error" {
            # Arrange - This is the specific bug we're testing
            New-Item -Path $script:TestPath -ItemType Directory -Force | Out-Null
            # Directory exists but is completely empty (no files, no subdirs)
            
            # Act & Assert - This was the failing scenario
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue } | Should -Not -Throw
        }

        It "Should handle non-existent directory" {
            # Arrange - TestPath doesn't exist
            $script:TestPath | Should -Not -Exist
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath -InformationAction SilentlyContinue } | Should -Not -Throw
        }

        It "Should properly detect directory with hidden files" {
            # Arrange
            New-Item -Path $script:TestPath -ItemType Directory -Force | Out-Null
            $hiddenFile = New-Item -Path "$script:TestPath\.hidden" -ItemType File -Force
            $hiddenFile.Attributes = [System.IO.FileAttributes]::Hidden
            
            # Act & Assert
            { New-PstModule -Path $script:TestPath } | Should -Throw "*is not empty*"
        }
    }
}