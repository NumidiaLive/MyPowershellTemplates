---
name: Cleanup - Remove Legacy GUI Files
about: Remove legacy GUI project files to focus on cmdlet functionality
title: 'Remove legacy GUI project files (Gui/ directory)'
labels: cleanup, technical-debt
assignees: ''
---

## Description

Remove the legacy GUI project files from the repository. These files were part of an earlier attempt to create GUI functionality, but the current focus should be on completing and perfecting the core cmdlet functionality before attempting any non-cmdlet driven GUIs.

## Files/Directories to Remove

The following files and directories should be removed from the project:

```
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
```

## Rationale

1. **Focus on Core Functionality**: Prioritize getting all cmdlets fully functional and production-ready
2. **Reduce Maintenance Overhead**: Less code to maintain and keep updated
3. **Cleaner Repository**: Remove unused/incomplete features that may confuse contributors
4. **Clear Direction**: Signal that the current focus is cmdlet-based functionality

## Tasks

- [ ] Review the `Gui/` directory contents to ensure no actively used code will be removed
- [ ] Remove the entire `Gui/` directory and all its contents
- [ ] Check for any references to the GUI files in other parts of the codebase
- [ ] Update any documentation that references the GUI functionality
- [ ] Update `.gitignore` if there are GUI-specific entries that are no longer needed
- [ ] Verify build scripts (`build.ps1`) don't reference the GUI project
- [ ] Run all tests to ensure removal doesn't break existing functionality

## Verification Steps

After removal:
1. Run `Invoke-Pester` to ensure all tests still pass
2. Run `Invoke-ScriptAnalyzer` to ensure no new issues
3. Execute `build.ps1` to verify the build process still works
4. Manually verify the module loads correctly: `Import-Module .\src\MyPowerShellTemplates`

## Future Considerations

Once all cmdlets are fully functional and production-ready, GUI functionality can be reconsidered as a separate feature with proper planning and implementation strategy.

## Notes

This is a straightforward cleanup task that should be completed early to prevent any confusion about the project's current direction and priorities.
