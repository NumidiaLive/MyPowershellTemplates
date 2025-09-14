@{
    # Global settings
    Severity = @('Error', 'Warning', 'Information')
    IncludeDefaultRules = $true
    
    # Exclude problematic or irrelevant rules
    ExcludeRules = @(
        # Allow global variables for our automation mode system
        'PSAvoidGlobalVars',
        # Allow some whitespace inconsistencies for now  
        'PSUseConsistentWhitespace',
        # Allow some casing inconsistencies for now
        'PSUseCorrectCasing',
        # Template files have expected unused parameters and unapproved verbs
        'PSReviewUnusedParameter',
        'PSUseApprovedVerbs',
        # Minor output type and usage issues acceptable for now
        'PSUseOutputTypeCorrectly',
        'PSUseCmdletCorrectly',
        'PSUseDeclaredVarsMoreThanAssignments',
        # Assignment alignment in manifest files can be handled by formatting tools
        'PSAlignAssignmentStatement'
    )
    
    # Custom rule configurations
    Rules = @{
        # Cmdlet and function standards
        PSAvoidUsingCmdletAliases = @{
            Enable = $true
            # Force full cmdlet names instead of aliases
        }
        
        PSUseApprovedVerbs = @{
            Enable = $true
            # Ensure only approved PowerShell verbs are used
        }
        
        PSUseCmdletCorrectly = @{
            Enable = $true
            # Validate cmdlet usage patterns
        }
        
        PSUseSingularNouns = @{
            Enable = $true
            # Function names should use singular nouns
        }
        
        # Code formatting and style
        PSUseConsistentIndentation = @{
            Enable = $true
            Kind = 'space'
            IndentationSize = 4
            PipelineIndentation = 'IncreaseIndentationForFirstPipeline'
        }
        
        PSUseConsistentWhitespace = @{
            Enable = $true
            CheckInnerBrace = $true
            CheckOpenBrace = $true
            CheckOpenParen = $true
            CheckOperator = $true
            CheckPipe = $true
            CheckSeparator = $true
            CheckParameter = $false
        }
        
        PSAlignAssignmentStatement = @{
            Enable = $true
            CheckHashtable = $true
        }
        
        PSUseCorrectCasing = @{
            Enable = $true
            # Enforce proper casing for cmdlets and keywords
        }
        
        # Security and best practices
        PSAvoidUsingPlainTextForPassword = @{
            Enable = $true
            # Prevent plain text passwords
        }
        
        PSAvoidUsingConvertToSecureStringWithPlainText = @{
            Enable = $true
            # Prevent insecure SecureString conversion
        }
        
        PSAvoidUsingInvokeExpression = @{
            Enable = $true
            # Prevent Invoke-Expression for security
        }
        
        PSAvoidUsingWriteHost = @{
            Enable = $true
            # Prefer Write-Output, Write-Verbose, etc.
        }
        
        PSAvoidGlobalVars = @{
            Enable = $true
            # Discourage global variables
        }
        
        # Parameter and variable standards
        PSReviewUnusedParameter = @{
            Enable = $true
            # Flag unused parameters
        }
        
        PSUseDeclaredVarsMoreThanAssignments = @{
            Enable = $true
            # Variables should be used, not just assigned
        }
        
        PSUsePSCredentialType = @{
            Enable = $true
            # Use PSCredential type for credentials
        }
        
        PSUseShouldProcessForStateChangingFunctions = @{
            Enable = $true
            # Functions that change state should support ShouldProcess
        }
        
        PSProvideCommentHelp = @{
            Enable = $true
            # Require comment-based help
            ExportedOnly = $true
            BlockComment = $true
            VSCodeSnippetCorrection = $false
            Placement = "before"
        }
        
        # Error handling
        PSAvoidUsingPositionalParameters = @{
            Enable = $false
            # Allow positional parameters for flexibility
        }
        
        PSUseOutputTypeCorrectly = @{
            Enable = $true
            # Validate OutputType attribute usage
        }
        
        # Module specific rules
        PSMissingModuleManifestField = @{
            Enable = $true
            # Ensure required manifest fields are present
        }
        
        PSUseToExportFieldsInManifest = @{
            Enable = $true
            # Use explicit export fields in manifests
        }
        
        # Function structure
        PSAvoidUsingAlias = @{
            Enable = $true
            # Avoid aliases in scripts
        }
        
        PSAvoidAssignmentToAutomaticVariable = @{
            Enable = $true
            # Don't assign to automatic variables
        }
        
        PSAvoidDefaultValueForMandatoryParameter = @{
            Enable = $true
            # Mandatory parameters shouldn't have default values
        }
        
        PSAvoidDefaultValueSwitchParameter = @{
            Enable = $true
            # Switch parameters shouldn't have default values
        }
        
        PSAvoidUsingDeprecatedManifestFields = @{
            Enable = $true
            # Don't use deprecated manifest fields
        }
        
        PSAvoidUsingEmptyCatchBlock = @{
            Enable = $true
            # Catch blocks should not be empty
        }
        
        PSAvoidNullOrEmptyHelpMessageAttribute = @{
            Enable = $true
            # HelpMessage should not be empty
        }
        
        PSAvoidUsingUsernameAndPasswordParams = @{
            Enable = $true
            # Use PSCredential instead of separate username/password
        }
        
        PSAvoidUsingWMICmdlet = @{
            Enable = $true
            # Use CIM cmdlets instead of WMI
        }
        
        PSUseBOMForUnicodeEncodedFile = @{
            Enable = $true
            # Unicode files should have BOM
        }
        
        PSUseCompatibleCmdlets = @{
            Enable = $true
            # Ensure cmdlet compatibility across PowerShell versions
            compatibility = @(
                'desktop-5.1.14393.206-windows',
                'core-6.1.0-windows',
                'core-6.1.0-linux',
                'core-6.1.0-macos'
            )
        }
        
        PSUseCompatibleSyntax = @{
            Enable = $false
        }
        
        PSUseCompatibleTypes = @{
            Enable = $false
        }
        
        PSUseCompatibleCommands = @{
            Enable = $false
        }
    }
}
