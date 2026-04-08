# Testing Guide

#testing #pester #quality-assurance #powershell

## Overview

This guide outlines the testing strategy and standards for MyPowerShellTemplates, including Pester testing, PSScriptAnalyzer integration, and quality assurance processes.

For Linux system-wide PowerShell installation and first-run setup, see [[LINUX-SETUP]].

## Testing Framework

## VS Code Stability During Test Runs

Large Pester output can make the VS Code terminal unresponsive on some systems.
Use normal or minimal verbosity for day-to-day runs, and only enable detailed
verbosity for troubleshooting.

Recommended local commands:

```powershell
# Safe default (summary-level output)
./build.ps1 -Task Test

# Minimal console output, artifacts still written
./build.ps1 -Task Test -TestOutputVerbosity None

# Troubleshooting mode (more output)
./build.ps1 -Task Test -TestOutputVerbosity Detailed
```

If VS Code becomes unresponsive, reopen the window and rerun with
`-TestOutputVerbosity None`.

### Pester 5.x
We use **Pester 5.x** as our primary testing framework for:
- Unit testing individual functions
- Integration testing module functionality
- Mocking external dependencies
- Code coverage analysis

### PSScriptAnalyzer
Static code analysis tool for:
- Code quality enforcement
- Best practice validation
- Security vulnerability detection
- Style guide compliance

## Test Structure

### Directory Organization
```
tests/
├── Unit/                      # Unit tests for individual functions
│   ├── New-PstFunction.Tests.ps1
│   ├── New-PstModule.Tests.ps1
│   └── New-PstScript.Tests.ps1
├── Integration/               # Integration tests
│   ├── ModuleImport.Tests.ps1
│   └── TemplateGeneration.Tests.ps1
└── TestHelpers/               # Shared test utilities
    ├── TestUtilities.ps1
    └── MockData.ps1
```

### Naming Conventions
- Test files: `[FunctionName].Tests.ps1`
- Test functions: `Describe "[FunctionName]"`
- Test cases: `It "Should [expected behavior]"`

## Unit Testing Standards

### Test Template
```powershell
BeforeAll {
    # Import module under test
    $modulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates"
    Import-Module $modulePath -Force
    
    # Import test utilities
    . (Join-Path (Join-Path $PSScriptRoot "..") "TestHelpers/TestUtilities.ps1")
}

Describe "New-PstFunction" {
    Context "When valid parameters are provided" {
        It "Should create a function file with correct name" {
            # Arrange
            $verb = "Get"
            $noun = "TestData"
            $expectedFileName = "Get-TestData.ps1"
            
            # Act
            $result = New-PstFunction -Verb $verb -Noun $noun
            
            # Assert
            $result | Should -Not -BeNullOrEmpty
            Test-Path $expectedFileName | Should -Be $true
            
            # Cleanup
            Remove-Item $expectedFileName -ErrorAction SilentlyContinue
        }
        
        It "Should replace template placeholders correctly" {
            # Arrange
            $verb = "Set"
            $noun = "Configuration"
            
            # Act
            New-PstFunction -Verb $verb -Noun $noun
            $content = Get-Content "Set-Configuration.ps1" -Raw
            
            # Assert
            $content | Should -Match "Function Set-Configuration"
            $content | Should -Not -Match "Verb-Noun"
            
            # Cleanup
            Remove-Item "Set-Configuration.ps1" -ErrorAction SilentlyContinue
        }
    }
    
    Context "When invalid parameters are provided" {
        It "Should throw an error for invalid verb" {
            { New-PstFunction -Verb "InvalidVerb" -Noun "Test" } | Should -Throw
        }
        
        It "Should throw an error for empty noun" {
            { New-PstFunction -Verb "Get" -Noun "" } | Should -Throw
        }
        
        It "Should throw an error for null parameters" {
            { New-PstFunction -Verb $null -Noun "Test" } | Should -Throw
            { New-PstFunction -Verb "Get" -Noun $null } | Should -Throw
        }
    }
    
    Context "When using ShouldProcess" {
        It "Should support WhatIf parameter" {
            { New-PstFunction -Verb "Get" -Noun "Test" -WhatIf } | Should -Not -Throw
        }
        
        It "Should not create files when WhatIf is used" {
            New-PstFunction -Verb "Get" -Noun "WhatIfTest" -WhatIf
            Test-Path "Get-WhatIfTest.ps1" | Should -Be $false
        }
    }
}

AfterAll {
    # Cleanup any test artifacts
    Remove-Item "*.ps1" -ErrorAction SilentlyContinue
}
```

### Test Categories

#### Happy Path Tests
- Valid parameter combinations
- Expected successful outcomes
- Typical usage scenarios

#### Edge Case Tests  
- Boundary conditions
- Unusual but valid inputs
- Performance with large datasets

#### Error Handling Tests
- Invalid parameters
- Missing dependencies
- Permission issues
- Network failures

#### ShouldProcess Tests
- WhatIf functionality
- Confirm parameter behavior
- Impact assessment

## Integration Testing

### Module Integration Tests
```powershell
Describe "Module Integration Tests" {
    Context "Module Import" {
        It "Should import without errors" {
            $modulePath = Join-Path (Join-Path (Join-Path $PSScriptRoot "..") "..") "src/MyPowerShellTemplates"
            { Import-Module $modulePath -Force } | Should -Not -Throw
        }
        
        It "Should export all expected functions" {
            $module = Get-Module MyPowerShellTemplates
            $exportedFunctions = $module.ExportedFunctions.Keys
            
            $expectedFunctions = @(
                'New-PstFunction',
                'New-PstModule', 
                'New-PstScript',
                'Open-PstGuiFunctionSelector'
            )
            
            foreach ($function in $expectedFunctions) {
                $exportedFunctions | Should -Contain $function
            }
        }
    }
    
    Context "Template System Integration" {
        It "Should generate valid PowerShell code" {
            # Test that generated templates are syntactically correct
            New-PstFunction -Verb "Test" -Noun "Integration"
            
            # Parse the generated file
            $tokens = $null
            $errors = $null
            $ast = [System.Management.Automation.Language.Parser]::ParseFile(
                "Test-Integration.ps1", [ref]$tokens, [ref]$errors
            )
            
            $errors | Should -BeNullOrEmpty
            $ast | Should -Not -BeNullOrEmpty
            
            # Cleanup
            Remove-Item "Test-Integration.ps1" -ErrorAction SilentlyContinue
        }
    }
}
```

## Code Coverage

### Coverage Requirements
- **Minimum 90%** code coverage for all public functions
- **100%** coverage for critical security functions
- **80%** coverage for private/internal functions

### Coverage Analysis
```powershell
# Run tests with code coverage
$coverageFiles = Get-ChildItem -Path "src\" -Include "*.ps1" -Recurse
Invoke-Pester -Path "tests\" -CodeCoverage $coverageFiles -CodeCoverageOutputFile "coverage.xml"
```

### Coverage Reporting
- Generate HTML coverage reports
- Track coverage trends over time
- Fail builds below coverage threshold

## PSScriptAnalyzer Integration

### Analyzer Configuration
```powershell
# PSScriptAnalyzerSettings.psd1
@{
    Severity = @('Error', 'Warning', 'Information')
    IncludeDefaultRules = $true
    ExcludeRules = @()
    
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
        PSUseCmdletCorrectly = @{
            Enable = $true
        }
        PSUseApprovedVerbs = @{
            Enable = $true
        }
    }
}
```

### Running Analysis
```powershell
# Analyze all PowerShell files
Invoke-ScriptAnalyzer -Path "src\" -Recurse -Settings "PSScriptAnalyzerSettings.psd1"

# Analyze specific file
Invoke-ScriptAnalyzer -Path "src\MyPowerShellTemplates\Public\New-PstFunction.ps1"

# Export results
Invoke-ScriptAnalyzer -Path "src\" -Recurse | Export-Csv "analysis-results.csv"
```

## Test Data Management

### Test Fixtures
```powershell
# TestData.ps1
$script:TestTemplates = @{
    'Function' = @{
        Path = "$PSScriptRoot\Fixtures\function-template.ps1"
        ExpectedOutput = 'function Test-Function { }'
    }
    'Module' = @{
        Path = "$PSScriptRoot\Fixtures\module-template.zip"
        ExpectedFiles = @('ModuleName.psd1', 'ModuleName.psm1')
    }
}

function Get-TestTemplate {
    param([string]$Type)
    return $script:TestTemplates[$Type]
}
```

### Mock Objects
```powershell
# Mock file system operations
Mock Test-Path { return $true } -ParameterFilter { $Path -eq "template.ps1" }
Mock Get-Content { return "Template Content" } -ParameterFilter { $Path -eq "template.ps1" }
Mock Set-Content { } -ParameterFilter { $Path -match "\.ps1$" }
```

## Continuous Integration

### GitHub Actions Integration
```yaml
# .github/workflows/test.yml
name: Test
on: [push, pull_request]

jobs:
  test:
    runs-on: windows-latest
    strategy:
      matrix:
        psversion: ['5.1', '7.2', '7.3']
    
    steps:
    - uses: actions/checkout@v3
    
    - name: Install Pester
      shell: pwsh
      run: Install-Module -Name Pester -Force -Scope CurrentUser
      
    - name: Install PSScriptAnalyzer  
      shell: pwsh
      run: Install-Module -Name PSScriptAnalyzer -Force -Scope CurrentUser
      
    - name: Run Pester Tests
      shell: pwsh
      run: |
        $config = New-PesterConfiguration
        $config.Run.Path = './tests'
        $config.CodeCoverage.Enabled = $true
        $config.TestResult.Enabled = $true
        $config.TestResult.OutputPath = './TestResults.xml'
        Invoke-Pester -Configuration $config
        
    - name: Run PSScriptAnalyzer
      shell: pwsh
      run: |
        $results = Invoke-ScriptAnalyzer -Path './src' -Recurse
        if ($results) {
          $results | Format-Table
          throw "PSScriptAnalyzer found issues"
        }
```

## Test Execution

### Local Testing
```powershell
# Run all tests
Invoke-Pester -Path "tests\"

# Run specific test file
Invoke-Pester -Path "tests\Unit\New-PstFunction.Tests.ps1"

# Run with code coverage
Invoke-Pester -Path "tests\" -CodeCoverage "src\**\*.ps1"

# Run in CI mode
Invoke-Pester -Path "tests\" -CI
```

### Performance Testing
```powershell
Describe "Performance Tests" {
    It "Should complete function generation within acceptable time" {
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        
        New-PstFunction -Verb "Get" -Noun "Performance"
        
        $stopwatch.Stop()
        $stopwatch.ElapsedMilliseconds | Should -BeLessThan 5000
        
        Remove-Item "Get-Performance.ps1" -ErrorAction SilentlyContinue
    }
}
```

## Best Practices

### Test Organization
- Group related tests in `Context` blocks
- Use descriptive test names that explain expected behavior
- Keep tests focused and independent
- Use appropriate assertions for different data types

### Test Maintenance
- Review and update tests when adding features
- Remove obsolete tests when functionality changes
- Keep test code clean and readable
- Document complex test scenarios

### Debugging Tests
- Use `Write-Host` for debugging information
- Set breakpoints in test code
- Run individual test cases during development
- Use `-Show All` parameter for detailed output

## Links

- [[PSScriptAnalyzer Configuration]]
- [[Pester Best Practices]]
- [[Code Coverage Analysis]]
- [[CI/CD Integration]]
