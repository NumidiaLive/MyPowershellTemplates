<#
.SYNOPSIS
    Creates GitHub issues for MyPowerShellTemplates project improvements.

.DESCRIPTION
    This script uses the GitHub CLI to create two issues:
    1. Feature request for -IncludeProjectLayout parameter
    2. Cleanup task to remove legacy GUI files

.NOTES
    Requires GitHub CLI (gh) to be installed and authenticated.
    Run 'gh auth login' if not already authenticated.
#>

[CmdletBinding()]
param()

# Check if gh CLI is available
if (-not (Get-Command gh -ErrorAction SilentlyContinue)) {
    Write-Error "GitHub CLI (gh) is not installed. Please install from: https://cli.github.com/"
    exit 1
}

# Check authentication
$authStatus = gh auth status 2>&1
if ($LASTEXITCODE -ne 0) {
    Write-Error "Not authenticated with GitHub CLI. Please run: gh auth login"
    exit 1
}

Write-Host "Creating GitHub issues..." -ForegroundColor Cyan

# Issue 1: Project Layout Support
$issue1Body = @"
## Feature Description

Add an optional ``-IncludeProjectLayout`` switch parameter to the following cmdlets:
- ``New-PstFunction``
- ``New-PstModule``
- ``New-PstScript``

When this switch is enabled, the cmdlet should create a complete project structure including:
- ``src/`` - Source code directory
- ``tests/`` - Test files directory (Unit and Integration subdirectories)
- ``docs/`` - Documentation directory
- Additional standard files (README.md, .gitignore, etc.)

## Current Behavior

Currently, the cmdlets create only the core file(s):
- ``New-PstFunction`` creates a single ``.ps1`` function file
- ``New-PstModule`` creates a module structure from a zip template
- ``New-PstScript`` creates a single script file

## Proposed Behavior

When ``-IncludeProjectLayout`` switch is specified:

``````powershell
# Example usage
New-PstFunction -Verb Get -Noun Data -IncludeProjectLayout
``````

This should create:
``````
Get-Data/
├── src/
│   └── Get-Data.ps1
├── tests/
│   ├── Unit/
│   │   └── Get-Data.Tests.ps1
│   └── Integration/
├── docs/
│   └── README.md
├── .gitignore
└── README.md
``````

## Implementation Considerations

### Option 1: Programmatic Generation
- Generate the structure and files programmatically within the cmdlet logic
- Pros: More maintainable, no template files to manage
- Cons: More complex code logic

### Option 2: Template-Based
- Update/add templates in the Resources/Samples directory
- Create templates for each project type with the full structure
- Pros: Easier to modify templates, cleaner cmdlet code
- Cons: More template files to maintain

### Recommendation
Consider starting with **Option 1 (Programmatic)** for flexibility, with templates only for the actual code files (function/module/script content).

## Acceptance Criteria

- [ ] Add ``-IncludeProjectLayout`` switch parameter to ``New-PstFunction``
- [ ] Add ``-IncludeProjectLayout`` switch parameter to ``New-PstModule``
- [ ] Add ``-IncludeProjectLayout`` switch parameter to ``New-PstScript``
- [ ] Create standardized project directory structure when switch is used
- [ ] Generate appropriate template files for each directory (README, test files, etc.)
- [ ] Add Pester tests for the new functionality
- [ ] Update cmdlet help documentation with examples
- [ ] Ensure PSScriptAnalyzer compliance
- [ ] Achieve minimum 90% code coverage for new code

## Additional Notes

This enhancement aligns with PowerShell best practices and will help users quickly scaffold production-ready projects with proper testing and documentation structure.

## Related Issues

- Consider creating a separate issue for updating existing resource samples if template-based approach is chosen
"@

# Issue 2: Remove Legacy GUI Files
$issue2Body = @"
## Description

Remove the legacy GUI project files from the repository. These files were part of an earlier attempt to create GUI functionality, but the current focus should be on completing and perfecting the core cmdlet functionality before attempting any non-cmdlet driven GUIs.

## Files/Directories to Remove

The following files and directories should be removed from the project:

``````
Gui/
├── App.config
├── App.xaml
├── App.xaml.cs
├── Gui.csproj
├── Gui.sln
├── MainWindow.xaml
├── MainWindow.xaml.cs
├── obj/
└── Properties/
``````

## Rationale

1. **Focus on Core Functionality**: Prioritize getting all cmdlets fully functional and production-ready
2. **Reduce Maintenance Overhead**: Less code to maintain and keep updated
3. **Cleaner Repository**: Remove unused/incomplete features that may confuse contributors
4. **Clear Direction**: Signal that the current focus is cmdlet-based functionality

## Tasks

- [ ] Review the ``Gui/`` directory contents to ensure no actively used code will be removed
- [ ] Remove the entire ``Gui/`` directory and all its contents
- [ ] Check for any references to the GUI files in other parts of the codebase
- [ ] Update any documentation that references the GUI functionality
- [ ] Update ``.gitignore`` if there are GUI-specific entries that are no longer needed
- [ ] Verify build scripts (``build.ps1``) don't reference the GUI project
- [ ] Run all tests to ensure removal doesn't break existing functionality

## Verification Steps

After removal:
1. Run ``Invoke-Pester`` to ensure all tests still pass
2. Run ``Invoke-ScriptAnalyzer`` to ensure no new issues
3. Execute ``build.ps1`` to verify the build process still works
4. Manually verify the module loads correctly: ``Import-Module .\src\MyPowerShellTemplates``

## Future Considerations

Once all cmdlets are fully functional and production-ready, GUI functionality can be reconsidered as a separate feature with proper planning and implementation strategy.

## Notes

This is a straightforward cleanup task that should be completed early to prevent any confusion about the project's current direction and priorities.
"@

try {
    # Get existing labels
    Write-Host "`nChecking existing labels..." -ForegroundColor Yellow
    $existingLabels = gh label list --repo "NumidiaLive/MyPowershellTemplates" --json name --jq '.[].name' 2>$null
    
    # Define labels we want to use
    $labelsToCreate = @(
        @{name = "enhancement"; description = "New feature or request"; color = "a2eeef"}
        @{name = "feature"; description = "New functionality"; color = "0e8a16"}
        @{name = "cleanup"; description = "Code cleanup and refactoring"; color = "fef2c0"}
        @{name = "technical-debt"; description = "Technical debt that needs addressing"; color = "d93f0b"}
    )
    
    # Create missing labels
    foreach ($label in $labelsToCreate) {
        if ($existingLabels -notcontains $label.name) {
            Write-Host "Creating label: $($label.name)..." -ForegroundColor Gray
            gh label create $label.name --description $label.description --color $label.color --repo "NumidiaLive/MyPowershellTemplates" 2>$null | Out-Null
        }
    }

    # Create Issue 1
    Write-Host "`nCreating Issue 1: Project Layout Support..." -ForegroundColor Yellow
    $issue1 = gh issue create `
        --title "Add -IncludeProjectLayout switch parameter to New-Pst* cmdlets" `
        --body $issue1Body `
        --label "enhancement,feature" `
        --repo "NumidiaLive/MyPowershellTemplates"
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Issue 1 created successfully: $issue1" -ForegroundColor Green
    } else {
        Write-Error "Failed to create Issue 1"
        exit 1
    }

    # Create Issue 2
    Write-Host "`nCreating Issue 2: Remove Legacy GUI Files..." -ForegroundColor Yellow
    $issue2 = gh issue create `
        --title "Remove legacy GUI project files (Gui/ directory)" `
        --body $issue2Body `
        --label "cleanup,technical-debt" `
        --repo "NumidiaLive/MyPowershellTemplates"
    
    if ($LASTEXITCODE -eq 0) {
        Write-Host "✓ Issue 2 created successfully: $issue2" -ForegroundColor Green
    } else {
        Write-Error "Failed to create Issue 2"
        exit 1
    }

    Write-Host "`n✓ All issues created successfully!" -ForegroundColor Green
    Write-Host "`nView issues at: https://github.com/NumidiaLive/MyPowershellTemplates/issues" -ForegroundColor Cyan
}
catch {
    Write-Error "An error occurred: $_"
    exit 1
}
