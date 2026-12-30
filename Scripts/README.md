# MyPowerShellTemplates Scripts

This directory contains build, test, utility, and release management scripts for the MyPowerShellTemplates project.

## Release Management

Do **not** use `New-Release.ps1` to publish. `main` is protected, tags are created
by `tag-from-manifest.yml` after a merge-commit release, and the Gallery workflow
is dispatched by the owner from `main`.

Follow [docs/RELEASE-GUIDE.md](../docs/RELEASE-GUIDE.md). Current status is in
[docs/RELEASE-STATUS.md](../docs/RELEASE-STATUS.md).

`New-Release.ps1` remains in this folder as a historical helper. Its push-to-`main`
and manual-tag steps are blocked by branch protection and are not the supported
release path.

## 🧪 Pre-Commit Validation

### Test-PreCommit.ps1

The main pre-commit validation script that runs the same checks as the CI/CD pipeline locally.

**Basic Usage:**
```powershell
# Run all checks (recommended before committing)
.\scripts\Test-PreCommit.ps1

# Quick validation (faster, essential checks only)
.\scripts\Test-PreCommit.ps1 -Quick

# Skip specific check types
.\scripts\Test-PreCommit.ps1 -SkipTests
.\scripts\Test-PreCommit.ps1 -SkipAnalysis

# Verbose output for debugging
.\scripts\Test-PreCommit.ps1 -Verbose

# See what would be done without executing
.\scripts\Test-PreCommit.ps1 -WhatIf
```

**What it checks:**
- ✅ **PowerShell Syntax** - Validates all `.ps1` files parse correctly
- ✅ **Module Manifest** - Tests module manifest validity  
- ✅ **PSScriptAnalyzer** - Runs code quality analysis
- ✅ **Pester Tests** - Executes unit and integration tests
- ✅ **Git Status** - Checks for uncommitted changes
- ✅ **Prerequisites** - Ensures required modules are installed

**Exit Codes:**
- `0` = All checks passed ✅
- `1` = One or more checks failed ❌

### Quick Access Scripts

**pre-commit-hook.ps1** - Lightweight version for Git hooks
```powershell
.\scripts\pre-commit-hook.ps1
```

**test-precommit.bat** - Windows batch file wrapper
```cmd
scripts\test-precommit.bat
```

## 🔧 Setup Git Hooks (Optional)

To automatically run validation before each commit:

### Windows PowerShell:
```powershell
# Copy the hook to your Git hooks directory
Copy-Item "scripts\pre-commit-hook.ps1" ".git\hooks\pre-commit.ps1"

# Create a Git hook that calls the PowerShell script
@'
#!/bin/sh
powershell.exe -ExecutionPolicy Bypass -File ".git/hooks/pre-commit.ps1"
'@ | Out-File -FilePath ".git\hooks\pre-commit" -Encoding ASCII
```

### Linux/macOS:
```bash
# Copy and make executable
cp scripts/pre-commit-hook.ps1 .git/hooks/pre-commit
chmod +x .git/hooks/pre-commit
```

## 📋 Validation Levels

### Quick Mode (`-Quick`)
**Time:** ~30 seconds  
**Checks:** Essential validation only
- PowerShell syntax validation
- Module manifest test
- Basic PSScriptAnalyzer (errors only)
- Skip code coverage analysis

**Use when:** Before each commit, rapid feedback loop

### Full Mode (default)
**Time:** ~2-3 minutes  
**Checks:** Complete validation suite
- All Quick mode checks
- Full PSScriptAnalyzer analysis
- Complete Pester test suite
- Code coverage analysis
- Detailed reporting

**Use when:** Before pushing to remote, final validation

## 🎯 Integration with Development Workflow

### Recommended Workflow:

1. **During Development:**
   ```powershell
   # Quick check while coding
   .\scripts\Test-PreCommit.ps1 -Quick
   ```

2. **Before Committing:**
   ```powershell
   # Full validation
   .\scripts\Test-PreCommit.ps1
   ```

3. **Before Pushing:**
   ```powershell
   # Full validation with verbose output
   .\scripts\Test-PreCommit.ps1 -Verbose
   ```

### IDE Integration

**VS Code Tasks:** Add to `.vscode/tasks.json`:
```json
{
    "label": "Pre-commit Check",
    "type": "shell",
    "command": "pwsh",
    "args": ["-File", "scripts/Test-PreCommit.ps1", "-Quick"],
    "group": "test",
    "presentation": {
        "echo": true,
        "reveal": "always",
        "focus": false,
        "panel": "shared"
    },
    "problemMatcher": []
}
```

## 🔍 Troubleshooting

### Common Issues:

**"Module not found" errors:**
```powershell
# Install required modules manually
Install-Module -Name Pester, PSScriptAnalyzer -Force -Scope CurrentUser
```

**"Not in project root" error:**
```powershell
# Ensure you're in the project root directory
Set-Location "/path/to/MyPowerShellTemplates"
```

**PSScriptAnalyzer failures:**
```powershell
# Run analysis separately to see detailed issues
Invoke-ScriptAnalyzer -Path src -Recurse -Settings PSScriptAnalyzerSettings.psd1
```

**Pester test failures:**
```powershell
# Run tests separately with detailed output
Invoke-Pester -Path tests -Output Detailed
```

### Performance Optimization:

**Speed up tests:**
- Use `-Quick` for rapid feedback
- Use `-SkipTests` for syntax-only validation
- Run on specific files: modify script to accept `-Path` parameter

**Parallel execution:**
- The script runs checks sequentially for better error reporting
- For faster execution in CI/CD, use parallel jobs

## 📊 Quality Gates

The script enforces these quality standards:

| Check | Requirement | Configurable |
|-------|-------------|--------------|
| **Syntax Errors** | Zero tolerance | No |
| **PSScriptAnalyzer Errors** | Zero tolerance | No |
| **PSScriptAnalyzer Warnings** | ≤10 (configurable) | Yes |
| **Test Failures** | Zero tolerance | No |
| **Code Coverage** | ≥70% (local) | Yes |

**Configuration:** Edit the `$script:Config` hashtable in `Test-PreCommit.ps1`:
```powershell
$script:Config = @{
    MinimumCoverage = 70  # Adjust coverage threshold
    MaxWarnings = 10      # Adjust warning tolerance
    # ... other settings
}
```

## 🚀 Advanced Usage

### Custom Validation Rules:

Extend the script by adding new test functions:
```powershell
function Test-CustomRule {
    # Your custom validation logic
    return $true # or $false
}

# Add to main execution:
$results['Custom Rule'] = Test-CustomRule
```

### Integration with Other Tools:

The script can be extended to integrate with:
- **SonarQube** - Code quality analysis
- **SARIF** - Security analysis results
- **Chocolatey** - Package validation
- **Docker** - Container-based testing

## 📝 Logging and Reporting

**Output Locations:**
- **Test Results:** `temp/TestResults.xml`
- **Coverage:** `temp/coverage.xml`
- **Logs:** Console output (colorized)

**Continuous Integration:**
- Results compatible with Azure DevOps, GitHub Actions
- XML reports can be published to test result systems
- Coverage reports integrate with SonarQube, Codecov

---

*This validation system ensures code quality and prevents CI/CD pipeline failures by catching issues early in the development process.*