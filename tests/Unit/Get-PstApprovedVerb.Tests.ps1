BeforeAll {
    # Import the function
    $privateRoot = Join-Path (Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates") "Private"
    . (Join-Path $privateRoot "Get-PstApprovedVerb.ps1")
}

Describe "Get-PstApprovedVerb" {
    Context "When checking approved verbs" {
        It "Should return true for 'Get'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Get"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Set'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Set"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'New'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "New"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Remove'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Remove"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Invoke'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Invoke"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Test'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Test"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Write'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Write"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Read'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Read"
            
            # Assert
            $result | Should -Be $true
        }
    }
    
    Context "When checking unapproved verbs" {
        It "Should return false for 'Create'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Create"
            
            # Assert
            $result | Should -Be $false
        }
        
        It "Should return false for 'Delete'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Delete"
            
            # Assert
            $result | Should -Be $false
        }
        
        It "Should return false for 'Make'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Make"
            
            # Assert
            $result | Should -Be $false
        }
        
        It "Should return false for random word" {
            # Act
            $result = Get-PstApprovedVerb -Verb "RandomWord"
            
            # Assert
            $result | Should -Be $false
        }
        
        It "Should throw for empty string due to validation" {
            # Act & Assert - ValidateNotNullOrEmpty throws for empty string
            { Get-PstApprovedVerb -Verb "" } | Should -Throw
        }
    }
    
    Context "When checking case sensitivity" {
        It "Should be case-insensitive for 'get'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "get"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should be case-insensitive for 'GET'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "GET"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should be case-insensitive for 'GeT'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "GeT"
            
            # Assert
            $result | Should -Be $true
        }
    }
    
    Context "When checking less common approved verbs" {
        It "Should return true for 'ConvertTo'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "ConvertTo"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'ConvertFrom'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "ConvertFrom"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Enable'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Enable"
            
            # Assert
            $result | Should -Be $true
        }
        
        It "Should return true for 'Disable'" {
            # Act
            $result = Get-PstApprovedVerb -Verb "Disable"
            
            # Assert
            $result | Should -Be $true
        }
    }
}
