---
name: Feature - Project Layout Support
about: Add -IncludeProjectLayout parameter to cmdlets for standardized project structure
title: 'Add -IncludeProjectLayout switch parameter to New-Pst* cmdlets'
labels: enhancement, feature
assignees: ''
---

## Feature Description

Add an optional `-IncludeProjectLayout` switch parameter to the following cmdlets:
- `New-PstFunction`
- `New-PstModule`
- `New-PstScript`

When this switch is enabled, the cmdlet should create a complete project structure including:
- `src/` - Source code directory
- `tests/` - Test files directory (Unit and Integration subdirectories)
- `docs/` - Documentation directory
- Additional standard files (README.md, .gitignore, etc.)

## Current Behavior

Currently, the cmdlets create only the core file(s):
- `New-PstFunction` creates a single `.ps1` function file
- `New-PstModule` creates a module structure from a zip template
- `New-PstScript` creates a single script file

## Proposed Behavior

When `-IncludeProjectLayout` switch is specified:

```powershell
# Example usage
New-PstFunction -Verb Get -Noun Data -IncludeProjectLayout
```

This should create:
```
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
```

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

- [ ] Add `-IncludeProjectLayout` switch parameter to `New-PstFunction`
- [ ] Add `-IncludeProjectLayout` switch parameter to `New-PstModule`
- [ ] Add `-IncludeProjectLayout` switch parameter to `New-PstScript`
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
