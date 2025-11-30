# Changelog

All notable changes to MyPowerShellTemplates will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [1.3.0] - 2025-11-30

### Added
- **Project Layout Support**: New `-IncludeProjectLayout` parameter for all cmdlets
  - `New-PstFunction`: Creates complete project structure with src/, tests/Unit/, tests/Integration/, docs/ directories
  - `New-PstScript`: Creates project structure with standard PowerShell project layout
  - `New-PstModule`: Creates project structure for module development
  - Automatically generates README.md and .gitignore files when enabled

### Removed
- Legacy C# WPF GUI files (Gui/ directory) - functionality migrated to PowerShell-based GUI
- Obsolete Get-TestClean.ps1 script

### Fixed
- WhatIf support in `New-PstModule`: File operations now properly execute only when ShouldProcess returns true
- PSScriptAnalyzer trailing whitespace warnings

## [1.2.0] - 2025-11-10

### Added
- **PowerShell Complexity Levels Support**: New `ComplexityLevel` parameter for `New-PstFunction` and `New-PstScript`
  - Basic: Simple function with minimal structure for basic automation tasks
  - Moderate: Function with parameter validation, basic error handling, and help documentation
  - Complex: Full cmdlet features including begin/process/end blocks, pipeline support, ShouldProcess
- New template files: Function-Basic.ps1, Function-Moderate.ps1, Script-Basic.ps1, Script-Moderate.ps1, Script-Complex.ps1
- Comprehensive documentation for PowerShell complexity levels in `docs/POWERSHELL-COMPLEXITY-LEVELS.md`

### Fixed
- Cross-platform PowerShell compatibility issue with `Get-Content -Raw` parameter on Unix systems
- Resolved "parameter cannot be found that matches parameter name 'Raw'" error on PowerShell 7.x Linux/macOS
- Enhanced template path resolution for robust cross-platform operation

### Changed
- `New-PstFunction` now defaults to Complex complexity level for backward compatibility
- `New-PstScript` now defaults to Moderate complexity level for balanced functionality
- Improved error messages for template resolution debugging

### Technical
- All 54 tests pass across Windows, Ubuntu, and macOS platforms
- Support for PowerShell 5.1, 7.2, and 7.3 verified in CI/CD pipeline
- Enhanced cross-platform file content processing for template substitution

## [1.0.3] - 2025-09-20

### Fixed
- Fixed `New-PstModule` error when executing on empty directories where `$existingItems.Count` property was not found
- Enhanced array handling in directory validation to prevent PropertyNotFoundException

### Added
- Comprehensive unit tests for `New-PstModule` function
- Test coverage for empty directory edge cases and error scenarios

## [1.0.2] - 2024-XX-XX

### Added
- PowerShell Gallery release automation
- Comprehensive CI/CD pipeline with cross-platform testing
- Release preparation scripts and tooling
- Semantic versioning automation

### Changed
- Updated module manifest with PowerShell Gallery metadata
- Enhanced documentation with release guides

## [0.0.0.4] - 2024-09-14

### Added
- Complete GitHub Actions CI/CD pipeline
- Cross-platform testing on Windows, Linux, and macOS
- PowerShell 5.1, 7.2, and 7.3 compatibility testing
- Comprehensive Pester test suite with 26 tests
- PSScriptAnalyzer compliance validation
- Test coverage reporting with JaCoCo format
- GitHub test reporter integration
- Automated build and artifact creation
- Template-based code generation system
- GUI function selector with XAML interface
- Automation mode detection for CI/CD environments

### Functions
- `New-PstFunction` - Generate PowerShell functions from templates
- `New-PstModule` - Scaffold complete PowerShell modules with best practices
- `New-PstScript` - Create PowerShell scripts with proper structure
- `New-PstModuleManifest` - Generate module manifests with function exports
- `Open-PstGuiFunctionSelector` - Interactive template selection GUI
- `Get-PstAutomationMode` - Detect automation environments (CI/CD)
- `Set-PstAutomationMode` - Override automation mode detection

### Infrastructure
- Cross-platform path handling with pattern-based template resolution
- Module-scoped mocking for reliable test isolation
- JUnitXml format for test result reporting
- GitHub Actions permissions configuration for check runs
- PSScriptAnalyzer settings with zero-tolerance policy
- Comprehensive error handling and logging

### Testing
- Unit tests for all public functions
- Integration tests for template processing
- Parameter validation testing with reflection
- Cross-platform template file resolution testing
- Comprehensive mocking strategy for file system operations

### Documentation
- Comprehensive README with installation and usage instructions
- Testing guide with Pester best practices
- Project restructure documentation
- GitHub Copilot instructions for development standards

## [0.0.0.3] - 2024-08-24

### Added
- Initial template system
- Basic module structure
- Core function implementations

## [0.0.0.2] - 2024-08-20

### Added
- Project scaffolding
- Basic PowerShell module framework

## [0.0.0.1] - 2024-08-15

### Added
- Initial project creation
- Basic repository structure

---

## Release Types

- **Added**: New features
- **Changed**: Changes in existing functionality  
- **Deprecated**: Soon-to-be removed features
- **Removed**: Removed features
- **Fixed**: Bug fixes
- **Security**: Vulnerability fixes

## Links

- [PowerShell Gallery](https://www.powershellgallery.com/packages/MyPowerShellTemplates)
- [GitHub Repository](https://github.com/NumidiaLive/MyPowershellTemplates)
- [Release Guide](docs/RELEASE-GUIDE.md)
- [Contributing Guide](docs/CONTRIBUTING.md)