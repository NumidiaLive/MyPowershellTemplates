# Intelligent Code Generation System

## Overview

The Intelligent Code Generation system is a major enhancement to MyPowerShellTemplates that generates PowerShell code dynamically based on complexity levels, rather than just copying and modifying template files. This approach provides more flexibility, consistency, and customization options.

## Key Concepts

### Complexity Levels

The system supports three complexity levels that determine the features and patterns included in generated code:

| Level | Description | Target Audience |
|-------|-------------|-----------------|
| **Basic** | Simple, straightforward code for quick tasks | Beginners, simple scripts |
| **Standard** | Production-ready code with best practices | Intermediate, team scripts |
| **Advanced** | Enterprise-grade with full features | Production, complex systems |

### Template Mode vs Generator Mode

The public functions (`New-PstFunction`, `New-PstScript`, `New-PstModule`) now support two modes:

1. **Template Mode** (default): Traditional approach - copies template files and replaces placeholders
2. **Generator Mode** (`-UseGenerator`): New approach - generates code dynamically based on configuration

```powershell
# Template Mode (backward compatible)
New-PstFunction -Verb Get -Noun UserData -ComplexityLevel Complex

# Generator Mode (new)
New-PstFunction -Verb Get -Noun UserData -UseGenerator -Complexity Standard
```

## Using the Generator

### New-PstFunction with Generator

```powershell
# Basic function - minimal structure
New-PstFunction -Verb Get -Noun Data -UseGenerator -Complexity Basic

# Standard function with parameters
New-PstFunction -Verb Get -Noun UserProfile -UseGenerator -Complexity Standard `
    -Parameters @("UserId", "IncludeGroups") `
    -Synopsis "Retrieves user profile information"

# Advanced function with typed parameters
New-PstFunction -Verb Set -Noun Configuration -UseGenerator -Complexity Advanced `
    -Parameters @(
        @{ Name = "Path"; Type = "string"; Mandatory = $true; Pipeline = $true }
        @{ Name = "Value"; Type = "object"; Mandatory = $true }
        @{ Name = "Force"; Type = "switch" }
    ) `
    -Synopsis "Updates configuration settings" `
    -Description "Modifies configuration values with validation and backup support"
```

### New-PstScript with Generator

```powershell
# Basic script
New-PstScript -Name "Cleanup-TempFiles" -UseGenerator -Complexity Basic

# Standard production script
New-PstScript -Name "Deploy-Application" -UseGenerator -Complexity Standard `
    -Synopsis "Deploys application to target servers" `
    -Parameters @("ServerName", "Version")

# Advanced enterprise script
New-PstScript -Name "Migrate-Database" -UseGenerator -Complexity Advanced `
    -Synopsis "Performs database migration with full logging" `
    -Author "DevOps Team"
```

### New-PstModule with Generator

```powershell
# Standard module with generated .psm1
New-PstModule -Path "./modules/MyModule" -UseGenerator -Complexity Standard

# Advanced module with full features
New-PstModule -Path "./modules/EnterpriseModule" -UseGenerator -Complexity Advanced `
    -IncludeProjectLayout
```

## Complexity Level Features

### Function Complexity Features

| Feature | Basic | Standard | Advanced |
|---------|-------|----------|----------|
| Comment-based help | Synopsis, Description, Example | + Notes, Links | + Inputs, Outputs |
| CmdletBinding | ❌ | ✅ SupportsShouldProcess | ✅ + DefaultParameterSetName |
| Parameter validation | Basic | + ValidateNotNullOrEmpty | + ValidateSet, ValidateScript |
| Pipeline support | ❌ | ✅ | ✅ |
| Begin/Process/End blocks | Process only | All three | All three |
| Error handling | Basic try/catch | + Specific exceptions | + ThrowTerminatingError |
| Logging | Write-Verbose | + Write-Debug | + Write-Information |

### Script Complexity Features

| Feature | Basic | Standard | Advanced |
|---------|-------|----------|----------|
| #Requires statement | ❌ | ✅ Version 5.1 | ✅ + RunAsAdministrator |
| CmdletBinding | ❌ | ✅ | ✅ + ConfirmImpact |
| Regions | ❌ | ✅ | ✅ |
| Error handling | Basic try/catch | + finally block | + ThrowTerminatingError |
| Logging | Write-Output | Write-Verbose | Write-Log helper function |
| Progress tracking | ❌ | ❌ | ✅ Write-Progress |
| Transcript | ❌ | ❌ | ✅ Start-Transcript |

### Module Complexity Features

| Feature | Basic | Standard | Advanced |
|---------|-------|----------|----------|
| Function loading | Simple dot-source | Error handling per function | + Performance logging |
| Export mechanism | Export-ModuleMember | $FunctionsToExport array | $script:LoadedFunctions tracking |
| Dependency checks | ❌ | ❌ | ✅ Required modules |
| Module cleanup | ❌ | ❌ | ✅ OnRemove handler |
| Verbose output | ❌ | ✅ | ✅ + Timing info |

## Architecture

### Component Functions (Private)

The generator system uses a component-based architecture:

```
New-PstGeneratedCode (Orchestrator)
├── Get-PstComplexityFeatures    # Gets features for complexity/type
├── ConvertTo-PstParameterDefinition  # Normalizes parameter input
├── Get-PstApprovedVerb          # Validates PowerShell verbs
├── New-PstCommentBasedHelp      # Generates help block
├── New-PstParameterBlock        # Generates param() block
├── New-PstFunctionSignature     # Generates function declaration
├── New-PstBeginBlock            # Generates begin block
├── New-PstProcessBlock          # Generates process block
└── New-PstEndBlock              # Generates end block
```

For scripts and modules:
- `New-PstScriptContent` - Generates complete script content
- `New-PstModuleRootContent` - Generates .psm1 file content

### Complexity Schema

The complexity schema is defined in `Get-PstComplexitySchema` and controls:
- Which help sections to include
- CmdletBinding attributes
- Parameter validation levels
- Block structure (begin/process/end)
- Error handling patterns
- Logging mechanisms

## Parameter Definition Format

Parameters can be specified in two formats:

### Simple String Format
```powershell
-Parameters @("Name", "Path", "Force")
```
All parameters default to `[string]` type, non-mandatory.

### Hashtable Format
```powershell
-Parameters @(
    @{
        Name = "InputObject"
        Type = "object[]"
        Mandatory = $true
        Pipeline = $true
        Position = 0
        HelpMessage = "Objects to process"
        ValidationSet = @("Option1", "Option2")
    }
    @{
        Name = "Force"
        Type = "switch"
    }
)
```

### Supported Parameter Properties

| Property | Type | Default | Description |
|----------|------|---------|-------------|
| Name | string | Required | Parameter name |
| Type | string | "string" | PowerShell type |
| Mandatory | bool | $false | Required parameter |
| Pipeline | bool | $false | Accepts pipeline input |
| Position | int | $null | Positional argument |
| HelpMessage | string | "" | Parameter help text |
| ValidationSet | string[] | $null | Valid values |
| DefaultValue | object | $null | Default value |

## Examples

### Generate a Complete Function

```powershell
# Generate an Advanced data processing function
New-PstFunction -Verb Process -Noun DataBatch -UseGenerator -Complexity Advanced `
    -Parameters @(
        @{ Name = "InputPath"; Type = "string"; Mandatory = $true; Pipeline = $true }
        @{ Name = "OutputPath"; Type = "string"; Mandatory = $true }
        @{ Name = "BatchSize"; Type = "int"; DefaultValue = 100 }
        @{ Name = "Format"; Type = "string"; ValidationSet = @("CSV", "JSON", "XML") }
    ) `
    -Synopsis "Processes data files in batches" `
    -Description "Reads input files, processes in configurable batch sizes, and writes to output" `
    -Examples @(
        'Process-DataBatch -InputPath ".\data" -OutputPath ".\output"',
        'Get-ChildItem *.csv | Process-DataBatch -OutputPath ".\processed"'
    ) `
    -Author "Data Team"
```

### Generate an Enterprise Script

```powershell
New-PstScript -Name "Invoke-DatabaseMaintenance" -UseGenerator -Complexity Advanced `
    -Parameters @(
        @{ Name = "ServerInstance"; Type = "string"; Mandatory = $true }
        @{ Name = "Database"; Type = "string"; Mandatory = $true }
        @{ Name = "MaintenanceType"; Type = "string"; ValidationSet = @("Index", "Statistics", "Full") }
    ) `
    -Synopsis "Performs database maintenance operations" `
    -Description "Executes index rebuilds, statistics updates, or full maintenance based on selection" `
    -Author "DBA Team"
```

## Migration from Template Mode

If you have existing code using template mode, migration is straightforward:

### Before (Template Mode)
```powershell
New-PstFunction -Verb Get -Noun Data -ComplexityLevel Complex
```

### After (Generator Mode)
```powershell
New-PstFunction -Verb Get -Noun Data -UseGenerator -Complexity Advanced
```

### Complexity Level Mapping

| Old Template Level | New Generator Complexity |
|-------------------|-------------------------|
| Basic | Basic |
| Moderate | Standard |
| Complex | Advanced |

## Testing

The intelligent code generation system includes comprehensive Pester tests:

```powershell
# Run all generator tests
Invoke-Pester -Path ./tests/Unit/*Pst*.Tests.ps1

# Run specific component tests
Invoke-Pester -Path ./tests/Unit/New-PstGeneratedCode.Tests.ps1
```

Current test coverage: **193 tests** for generator components, **273 total** module tests.

## Troubleshooting

### Common Issues

**Q: Generated code has unbalanced braces**
A: The generator validates brace balance. If you see a warning, check your parameter definitions for special characters.

**Q: Verb warning appears**
A: The generator validates against approved PowerShell verbs. Use `Get-Verb` to see the list of approved verbs.

**Q: ValidationSet not appearing**
A: ValidationSet is only included for Standard and Advanced complexity levels. Check your -Complexity parameter.

### Debug Mode

Enable verbose output for troubleshooting:
```powershell
New-PstFunction -Verb Get -Noun Data -UseGenerator -Complexity Standard -Verbose
```

## Future Enhancements

Planned features for future releases:
- [ ] OutputType attribute support for Advanced functions
- [ ] Parameter set generation
- [ ] Custom code block injection points
- [ ] Template/Generator hybrid mode
- [ ] Configuration file support for defaults

## Related Documentation

- [POWERSHELL-COMPLEXITY-LEVELS](POWERSHELL-COMPLEXITY-LEVELS.md) - Detailed complexity level explanations
- [TESTING-GUIDE](TESTING-GUIDE.md) - Testing standards and practices
- [RELEASE-GUIDE](RELEASE-GUIDE.md) - Release process documentation
