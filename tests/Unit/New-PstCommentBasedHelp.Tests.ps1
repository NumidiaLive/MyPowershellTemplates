BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
    . (Join-Path $privateRoot "ConvertTo-PstParameterDefinition.ps1")
    . (Join-Path $privateRoot "New-PstCommentBasedHelp.ps1")
}

Describe "New-PstCommentBasedHelp" {
    Context "When generating Basic complexity help" {
        It "Should generate help with Synopsis" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Test description"
            
            # Assert
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "Test description"
        }
        
        It "Should generate help with Description" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Test description"
            
            # Assert
            $result | Should -Match "\.DESCRIPTION"
        }
        
        It "Should generate help with one Example" {
            # Arrange
            $examples = @("Test-Function -Param Value")
            
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Examples $examples -Description "Desc"
            
            # Assert
            $result | Should -Match "\.EXAMPLE"
            $result | Should -Match "Test-Function -Param Value"
        }
        
        It "Should NOT include Notes in Basic" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Desc"
            
            # Assert
            $result | Should -Not -Match "\.NOTES"
        }
        
        It "Should NOT include Link in Basic" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Desc"
            
            # Assert
            $result | Should -Not -Match "\.LINK"
        }
    }
    
    Context "When generating Standard complexity help" {
        It "Should include Notes section" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Description "Desc"
            
            # Assert
            $result | Should -Match "\.NOTES"
        }
        
        It "Should include Link section" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Description "Desc"
            
            # Assert
            $result | Should -Match "\.LINK"
        }
        
        It "Should include Version in Notes" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Description "Desc"
            
            # Assert
            $result | Should -Match "Version:"
        }
        
        It "Should include Author in Notes" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Description "Desc"
            
            # Assert
            $result | Should -Match "Author:"
        }
    }
    
    Context "When generating Advanced complexity help" {
        It "Should include all sections" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Advanced -Description "Desc"
            
            # Assert
            $result | Should -Match "\.SYNOPSIS"
            $result | Should -Match "\.DESCRIPTION"
            $result | Should -Match "\.NOTES"
            $result | Should -Match "\.LINK"
        }
        
        It "Should include InputType section" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Advanced -Description "Desc"
            
            # Assert
            $result | Should -Match "\.INPUTS"
        }
        
        It "Should include OutputType section" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Advanced -Description "Desc"
            
            # Assert
            $result | Should -Match "\.OUTPUTS"
        }
    }
    
    Context "When including parameters" {
        It "Should generate Parameter documentation" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; HelpMessage = "The file path" }
            )
            
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Parameters $params -Description "Desc"
            
            # Assert
            $result | Should -Match "\.PARAMETER Path"
        }
        
        It "Should include HelpMessage in Parameter docs" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; HelpMessage = "The file path" }
            )
            
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Standard -Parameters $params -Description "Desc"
            
            # Assert
            $result | Should -Match "The file path"
        }
    }
    
    Context "When generating output format" {
        It "Should wrap content in comment block" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Desc"
            
            # Assert
            $result | Should -Match "<#"
            $result | Should -Match "#>"
        }
        
        It "Should return string type" {
            # Act
            $result = New-PstCommentBasedHelp -FunctionName "Test-Function" -Complexity Basic -Description "Desc"
            
            # Assert
            $result | Should -BeOfType [string]
        }
    }
}
