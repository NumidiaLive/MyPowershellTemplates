# GitHub Copilot Instructions for MyPowerShellTemplates

## Project Overview
MyPowerShellTemplates is a PowerShell module development toolkit focused on template generation, module scaffolding, and PowerShell development best practices. This project emphasizes code quality, testing, and maintainable PowerShell development.

## Core Technologies & Frameworks
- **PowerShell 5.1+** (primary language)
- **Pester 5.x** (testing framework)
- **PSScriptAnalyzer** (static code analysis)
- **WPF/XAML** (GUI components)
- **GitHub Actions** (CI/CD)
- **Obsidian** (documentation)

## PowerShell Development Standards

### Code Style & Conventions
- Use **PascalCase** for function names following Verb-Noun pattern
- Use **approved PowerShell verbs** only (Get, Set, New, Remove, etc.)
- Use **camelCase** for parameter names
- Use **UPPERCASE** for constants and environment variables
- Use **kebab-case** for file names containing hyphens
- Indent with **4 spaces**, no tabs
- Maximum line length of **120 characters**
- Use explicit parameter types and validation

### Function Structure Template
```powershell
function Verb-Noun {
    <#
    .SYNOPSIS
        Brief description of what the function does.
    
    .DESCRIPTION
        Detailed description of the function's purpose and behavior.
    
    .PARAMETER ParameterName
        Description of each parameter.
    
    .EXAMPLE
        Verb-Noun -Parameter Value
        Description of what this example does.
    
    .NOTES
        Version:        1.0
        Author:         Author Name
        Creation Date:  Date
        Purpose/Change: Initial function development
    
    .LINK
        Related links or documentation
    #>
    [CmdletBinding(SupportsShouldProcess)]
    param (
        [Parameter(Mandatory = $true, Position = 0, ValueFromPipeline = $true)]
        [ValidateNotNullOrEmpty()]
        [string]$ParameterName,
        
        [Parameter(Mandatory = $false)]
        [switch]$OptionalSwitch
    )
    
    begin {
        Write-Debug "Begin '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        # Initialization code
    }
    
    process {
        try {
            if ($PSCmdlet.ShouldProcess($Target, $Action)) {
                # Main function logic
            }
        }
        catch {
            $PSCmdlet.ThrowTerminatingError($_)
        }
    }
    
    end {
        Write-Debug "End '$($MyInvocation.MyCommand.Name)' at '$(Get-Date)'"
        # Cleanup code
    }
}
```

### Module Structure Standards
```
src/MyPowerShellTemplates/
├── MyPowerShellTemplates.psd1    # Module manifest
├── MyPowerShellTemplates.psm1    # Root module file
├── Private/                       # Internal functions
│   ├── Get-*.ps1
│   └── Set-*.ps1
├── Public/                        # Exported functions
│   ├── New-*.ps1
│   └── Invoke-*.ps1
└── Resources/                     # Templates and assets
    ├── Templates/
    └── XAML/
```

## Testing Guidelines

### Pester Test Structure
- **Unit tests** in `tests/Unit/` for individual functions
- **Integration tests** in `tests/Integration/` for module functionality
- **Test file naming**: `[FunctionName].Tests.ps1`
- **Minimum 90% code coverage** required
- **Test all parameter combinations** and edge cases

### Pester Test Template
```powershell
BeforeAll {
    Import-Module "$PSScriptRoot\..\..\src\MyPowerShellTemplates" -Force
}

Describe "Verb-Noun" {
    Context "When valid parameters are provided" {
        It "Should return expected output" {
            # Arrange
            $expectedResult = "expected"
            
            # Act
            $result = Verb-Noun -Parameter "value"
            
            # Assert
            $result | Should -Be $expectedResult
        }
    }
    
    Context "When invalid parameters are provided" {
        It "Should throw an error for null parameter" {
            { Verb-Noun -Parameter $null } | Should -Throw
        }
    }
    
    Context "When using ShouldProcess" {
        It "Should support WhatIf" {
            { Verb-Noun -Parameter "value" -WhatIf } | Should -Not -Throw
        }
    }
}
```

## PSScriptAnalyzer Rules

### Mandatory Rules (Zero Tolerance)
- **PSAvoidUsingCmdletAliases** - Always use full cmdlet names
- **PSAvoidUsingWriteHost** - Use Write-Output, Write-Verbose, etc.
- **PSUseCmdletCorrectly** - Proper cmdlet usage patterns
- **PSUseApprovedVerbs** - Only approved PowerShell verbs
- **PSAvoidUsingInvokeExpression** - Security risk
- **PSUseSingularNouns** - Function names use singular nouns
- **PSReviewUnusedParameter** - Remove unused parameters

### Custom Rules Configuration
```powershell
@{
    Severity = @('Error', 'Warning')
    Rules = @{
        PSAvoidUsingCmdletAliases = @{
            Enable = $true
        }
        PSUseConsistentIndentation = @{
            Enable = $true
            Kind = 'space'
            IndentationSize = 4
        }
        PSUseConsistentWhitespace = @{
            Enable = $true
            CheckOpenBrace = $true
            CheckOpenParen = $true
        }
    }
}
```

## Error Handling Standards

### Preferred Error Handling Patterns
```powershell
# Use try-catch for expected errors
try {
    $result = Get-SomeData -Path $Path
}
catch [System.IO.FileNotFoundException] {
    Write-Error "File not found: $Path" -ErrorAction Stop
}
catch {
    $PSCmdlet.ThrowTerminatingError($_)
}

# Use Write-Error for non-terminating errors
if (-not (Test-Path $Path)) {
    Write-Error "Path does not exist: $Path" -ErrorAction Continue
    return
}

# Use $PSCmdlet.ThrowTerminatingError for fatal errors
if ($null -eq $CriticalParameter) {
    $errorRecord = [System.Management.Automation.ErrorRecord]::new(
        [System.ArgumentNullException]::new('CriticalParameter'),
        'NullParameter',
        [System.Management.Automation.ErrorCategory]::InvalidArgument,
        $CriticalParameter
    )
    $PSCmdlet.ThrowTerminatingError($errorRecord)
}
```

## Template Development Guidelines

### Template File Standards
- Store templates in `src/MyPowerShellTemplates/Resources/Templates/`
- Use `.template` extension for template files
- Support parameter substitution using `{{ParameterName}}` syntax
- Include metadata headers in templates
- Validate template syntax before deployment

### Template Processing
```powershell
# Template parameter replacement pattern
$templateContent = Get-Content -Path $TemplatePath -Raw
$processedContent = $templateContent -replace '\{\{(\w+)\}\}', { 
    param($match)
    $parameterName = $match.Groups[1].Value
    return $Parameters[$parameterName] ?? $match.Value
}
```

## GUI Development (WPF/XAML)

### XAML Standards
- Store XAML files in `src/MyPowerShellTemplates/Resources/XAML/`
- Use descriptive element names
- Implement proper data binding
- Follow accessibility guidelines
- Support theming and customization

### PowerShell-XAML Integration
```powershell
# Load XAML properly
Add-Type -AssemblyName PresentationFramework
$xamlPath = Join-Path $PSScriptRoot "Resources\XAML\MainWindow.xaml"
$xaml = Get-Content -Path $xamlPath -Raw
$window = [Windows.Markup.XamlReader]::Parse($xaml)

# Event handling pattern
$window.FindName("ButtonName").Add_Click({
    param($sender, $e)
    # Event handler logic
})
```

## Documentation Standards

### Comment-Based Help
- **Every public function** must have complete comment-based help
- Include **multiple examples** showing different use cases
- Document **all parameters** with descriptions and examples
- Include **notes section** with version info and changes
- Add **related links** to relevant documentation

### README Documentation
- Clear project description and purpose
- Installation and setup instructions
- Usage examples for all major features
- Contribution guidelines
- Changelog and version history

### Obsidian Integration
- Use **markdown files** for all documentation
- Implement **cross-linking** between related concepts
- Create **index pages** for major topics
- Use **tags** for categorization
- Maintain **knowledge graph** relationships

## Build and Release Process

### Version Management
- Use **semantic versioning** (MAJOR.MINOR.PATCH)
- Update version in **module manifest** and **documentation**
- Maintain **CHANGELOG.md** with all changes
- Tag releases in Git with version numbers

### Build Process
```powershell
# Build script pattern
param(
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug'
)

# Clean previous builds
Remove-Item -Path "build" -Recurse -Force -ErrorAction SilentlyContinue

# Copy source to build directory
Copy-Item -Path "src\*" -Destination "build\" -Recurse

# Run tests
Invoke-Pester -Path "tests\" -OutputFile "TestResults.xml" -CI

# Analyze code
Invoke-ScriptAnalyzer -Path "build\" -Recurse -Settings "PSScriptAnalyzerSettings.psd1"
```

## Security Considerations

### Secure Coding Practices
- **Validate all inputs** including file paths and user data
- **Avoid Invoke-Expression** and dynamic code execution
- **Use proper escaping** for commands and file paths
- **Implement proper authentication** for sensitive operations
- **Log security-relevant events** appropriately

### Sensitive Data Handling
```powershell
# Use SecureString for passwords
[Parameter(Mandatory = $true)]
[System.Security.SecureString]$Password

# Convert SecureString safely
$credential = [System.Management.Automation.PSCredential]::new($Username, $Password)

# Clear sensitive variables
$Password = $null
[System.GC]::Collect()
```

## Performance Guidelines

### Optimization Patterns
- **Use pipeline processing** instead of collecting all objects
- **Implement begin/process/end** blocks appropriately
- **Cache expensive operations** when possible
- **Use StringBuilder** for string concatenation in loops
- **Profile performance** for critical functions

### Memory Management
```powershell
# Efficient pipeline processing
function Get-ProcessedData {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromPipeline = $true)]
        [object[]]$InputObject
    )
    
    process {
        foreach ($item in $InputObject) {
            # Process one item at a time
            $processedItem = ProcessItem $item
            Write-Output $processedItem
        }
    }
}
```

## CI/CD Integration

### GitHub Actions Workflow
- **Run Pester tests** on all PowerShell versions (5.1, 7.x)
- **Execute PSScriptAnalyzer** with zero-tolerance policy
- **Generate test coverage** reports
- **Build and package** module for releases
- **Deploy to PowerShell Gallery** on tagged releases

### Quality Gates
- All tests must pass
- PSScriptAnalyzer must report zero violations
- Minimum 90% code coverage required
- Documentation must be complete and up-to-date
- All public functions must have help documentation

## Specific Project Context

### Current Module Functions
- `New-PstFunction` - Creates PowerShell functions from templates
- `New-PstModule` - Scaffolds new PowerShell modules
- `New-PstScript` - Generates PowerShell scripts
- `Open-PstGuiFunctionSelector` - GUI for template selection

### Template System
- Function templates with parameter substitution
- Module scaffolding with best practices
- Script templates for common scenarios
- XAML templates for GUI development

### Integration Points
- GUI application for template selection
- File system operations for template management
- Git integration for version control
- PowerShell Gallery publishing support

When working on this project, prioritize code quality, comprehensive testing, and clear documentation. Follow PowerShell best practices and ensure all code passes PSScriptAnalyzer validation.
