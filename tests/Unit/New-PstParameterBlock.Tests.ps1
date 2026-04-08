BeforeAll {
    # Import required functions
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstComplexitySchema.ps1")
    . (Join-Path $privateRoot "Get-PstComplexityFeatures.ps1")
    . (Join-Path $privateRoot "ConvertTo-PstParameterDefinition.ps1")
    . (Join-Path $privateRoot "New-PstParameterBlock.ps1")
}

Describe "New-PstParameterBlock" {
    Context "When generating Basic complexity parameter block" {
        It "Should generate valid param block" {
            # Arrange
            $params = @(
                @{ Name = "Name"; Type = "string" }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Basic
            
            # Assert
            $result | Should -Match "param\s*\("
            $result | Should -Match "\)"
        }
        
        It "Should include parameter with type" {
            # Arrange
            $params = @(
                @{ Name = "Name"; Type = "string" }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Basic
            
            # Assert
            $result | Should -Match "\[string\]"
            $result | Should -Match '\$Name'
        }
        
        It "Should handle int type" {
            # Arrange
            $params = @(
                @{ Name = "Count"; Type = "int" }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Basic
            
            # Assert
            $result | Should -Match "\[int\]"
            $result | Should -Match '\$Count'
        }
    }
    
    Context "When generating Standard complexity parameter block" {
        It "Should include Parameter attribute" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; Mandatory = $true }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match "\[Parameter\("
        }
        
        It "Should include Mandatory in Parameter attribute" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; Mandatory = $true }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match "Mandatory\s*=\s*\`$true"
        }
        
        It "Should include Position when specified" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; Position = 0 }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match "Position\s*=\s*0"
        }
        
        It "Should include Pipeline support when specified" {
            # Arrange
            $params = @(
                @{ Name = "InputObject"; Type = "object"; Pipeline = $true }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match "ValueFromPipeline\s*=\s*\`$true"
        }
        
        It "Should include Mandatory attribute for mandatory params" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; Mandatory = $true }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match "Mandatory = \`$true"
        }
    }
    
    Context "When generating Advanced complexity parameter block" {
        It "Should include HelpMessage" {
            # Arrange
            $params = @(
                @{ Name = "Path"; Type = "string"; HelpMessage = "Enter the path" }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Advanced
            
            # Assert
            $result | Should -Match "HelpMessage"
        }
        
        It "Should include ValidationSet when specified" {
            # Arrange
            $params = @(
                @{ Name = "Level"; Type = "string"; ValidationSet = @("Low", "Medium", "High") }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Advanced
            
            # Assert
            $result | Should -Match "\[ValidateSet\("
            $result | Should -Match "Low"
            $result | Should -Match "Medium"
            $result | Should -Match "High"
        }
        
        It "Should include DefaultValue when specified" {
            # Arrange
            $params = @(
                @{ Name = "Timeout"; Type = "int"; DefaultValue = 30 }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Advanced
            
            # Assert
            $result | Should -Match '\$Timeout\s*=\s*30'
        }
    }
    
    Context "When handling multiple parameters" {
        It "Should separate parameters with commas" {
            # Arrange
            $params = @(
                @{ Name = "Name"; Type = "string" },
                @{ Name = "Path"; Type = "string" }
            )
            
            # Act
            $result = New-PstParameterBlock -Parameters $params -Complexity Standard
            
            # Assert
            $result | Should -Match '\$Name,'
            $result | Should -Match '\$Path[^,]'  # Last param should not have comma
        }
    }
    
    Context "When handling empty parameters" {
        It "Should generate empty param block for no parameters" {
            # Act
            $result = New-PstParameterBlock -Parameters @() -Complexity Basic
            
            # Assert
            $result | Should -Match "param\s*\("
            $result | Should -Match "\)"
        }
    }
}
