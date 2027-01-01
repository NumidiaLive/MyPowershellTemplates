# Changelog

All notable changes to MyPowerShellTemplates will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.0.0] - 2027-01-01

### Added
- Template complexity levels, already shipped in 1.2.0 and kept for 2.0.0: `New-PstFunction -ComplexityLevel Basic|Moderate|Complex` (default `Complex`) and `New-PstScript -ComplexityLevel` (default `Moderate`)
- [docs/MIGRATION-2.0.md](docs/MIGRATION-2.0.md) for the 2.0 breaking changes
- Inline TUI mode that stays in the current scrollback: `Show-PstTuiShowcase -Mode Inline`, `Read-PstInlineMenu`, `Read-PstInlineCheckbox`, `Read-PstInlineConfirm`, `Write-PstInlineSpinner`, and `Write-PstInlineProgress`
- Inline gallery demos for spinner styles, progress variants, task lists, radio, input, tables, panels, messages, status, countdown, log tail, and typewriter, documented in `docs/INLINE-GALLERY.md`
- Inline and display-mode widgets: `Read-PstInlineRadio`, `Read-PstInlineInput`, `Show-PstInlineMessage`, `Show-PstInlineTable`, `Read-PstUiRadio`, `Read-PstUiInput`, and `Show-PstUiMessage`
- `New-PstTuiScript -Template Inline` and `New-PstFunction -Template InlineTui` for PowerShell 5.1 or 7
- `Open-PstTuiFunctionSelector -Inline` arrow-key menu; the default numbered menu is unchanged
- `Measure-PstTuiRender` benchmark comparing fullscreen and inline render cost
- `docs/TUI-RENDERING.md` and `Examples/InlineTui/` samples for PowerShell 5.1 and 7
- Display-mode UI API for consumers: `Get-PstUiCapability`, `Read-PstUiMenu`, `Read-PstUiCheckbox`, `Read-PstUiConfirm`, `Show-PstUiList`, `Show-PstUiTable`, `Write-PstUiSpinner`, and `Write-PstUiProgress` with `-DisplayMode Auto|Cli|Inline|Fullscreen`
- `docs/COMPATIBILITY.md` SemVer promise for the exported UI API
- Public-readiness documentation: detailed [docs/RELEASE-GUIDE.md](docs/RELEASE-GUIDE.md) and owner checklist [docs/PUBLIC-READINESS.md](docs/PUBLIC-READINESS.md)
- `SECURITY.md`, `CODEOWNERS`, issue templates, and a pull request template
- PSScriptAnalyzer SARIF workflow and OpenSSF Scorecard workflow (Scorecard publishing and code scanning alerts apply after the repository is public)
- Dependabot updates for GitHub Actions, targeting `dev`
- README badges for CI, PowerShell Gallery version and downloads, OpenSSF Scorecard, and license

### Removed
- Compatibility alias `Open-PstGuiFunctionSelector`. Use `Open-PstTuiFunctionSelector`

### Fixed
- Fullscreen menu, checkbox, radio, confirm, input, spinner, progress, and theme fast paths now flush the rewritten rows. In-place updates were mutating the last painted frame and then diffing that frame against itself, so the highlight stayed on the first item until a full redraw
- Interactive detection no longer treats `-Command` as non-interactive. Cursor, VS Code, Windows Terminal, and `Start-Process ... -NoExit -Command` sessions with a real console can open the showcase again. Redirected streams, CI, `-NonInteractive`, and non-console hosts still skip the UI
- Inline menus, checkboxes, and confirm prompts rewrite their block in place. The previous painter saved an absolute cursor row, so a block drawn near the bottom of the buffer scrolled and the next key printed a second copy underneath. Redraws now move up by the previous physical height, including wrapped lines, and collapse to the summary when the widget finishes

### Changed
- Fullscreen TUI frame create, copy, and menu-key paths clone cached rows and update selection in place instead of walking every cell in PowerShell
- Spinner, progress, confirm, input, and theme ticks rewrite only the lines that changed
- Virtual terminal output is used whenever the host supports it, including Windows PowerShell 5.1
- Module import no longer writes to the success stream, so a RequiredModule consumer can emit JSON safely
- GitHub Actions in existing workflows are pinned to commit SHAs
- Release, version-control, contributing, and script docs now describe the protected `dev` → `main` merge-commit flow
- `ModuleVersion` is `2.0.0`. The display-mode UI API is stable in 2.x. Consumers should pin `ModuleVersion '2.0.0'` and `MaximumVersion '2.99.99'`
- The leftover `feature/complexity-levels` branch was reviewed against current `dev`. Its templates and `-ComplexityLevel` behaviour are already on `dev`, with later cross-platform sample fixes kept

## [1.6.0] - 2026-12-30

### Added
- Reusable private TUI rendering layer under `src/MyPowerShellTemplates/Private/Tui/` (pure string/state helpers plus console I/O with restore)
- `Show-PstTuiShowcase` — interactive widget gallery with `-Style Terminal|Classic|Modern|Auto`, `-Demo`, `-ListDemos`, and `-Ascii`
- `New-PstTuiScript` — scaffolds self-contained Basic or Interactive TUI scripts for PowerShell 5.1 or 7 (`-Name`, `-Path`, `-Template`, `-PSVersion`, `-Force`, `-WhatIf`)
- `New-PstFunction -Template Tui|InteractiveTui` and `-PSVersion 5.1|7` for TUI function scaffolding
- Interactive retro TUI examples in `Examples/InteractiveTui/` (not exported, not packaged for the PowerShell Gallery):
  - `Show-PstInteractiveTui51.ps1` — Windows PowerShell 5.1 compatible keyboard-driven console UI
  - `Show-PstInteractiveTui72.ps1` — PowerShell 7.2+ UI with `$PSStyle`/ANSI, alternate screen, Unicode spinners, and block progress bars
- `docs/TUI-DEVELOPMENT.md`, `docs/INTERACTIVE-TUI.md`, and `docs/COMMAND-REFERENCE.md`
- Unit and end-to-end Pester coverage for the TUI helpers, showcase catalog, generators, and InteractiveTui examples (`tests/Unit/TuiHelpers.Tests.ps1`, `tests/Unit/TuiFrame.Tests.ps1`, `tests/Unit/Show-PstTuiShowcase.Tests.ps1`, `tests/Unit/New-PstTuiScript.E2E.Tests.ps1`, `tests/Unit/InteractiveTui.Tests.ps1`)

### Changed
- `-Style Auto` (the default) uses the Terminal theme and keeps the host background. Classic blue is opt-in. Modern uses PowerShell 7 `$PSStyle`/ANSI when virtual terminal support is available and falls back to Terminal otherwise
- Showcase Theme demo is a live Terminal/Classic/Modern preview with swatches, widgets, and capability status
- `Open-PstTuiFunctionSelector` lists `New-PstTuiScript` and prompts for `Name`, `Path`, `Template`, and `PSVersion`

### Fixed
- Showcase rendering uses an off-screen frame buffer and dirty-region writes instead of clearing the whole screen on every tick
- Spinner and Theme demos draw every section, including in-place spinner glyphs
- Showcase and generated TUI scripts animate spinners in place on one line, separate from determinate progress bars
- Terminal theme selected rows stay readable: reverse video on VT, swapped host colours on ConsoleColor
- Showcase arrow keys apply immediately, drain queued repeats, and redraw only the old and new selected rows
- Showcase, generated TUI scripts, and InteractiveTui examples restore colours, cursor, and the alternate buffer on exit, and clear a Classic painted background on non-VT hosts
- Showcase switches console output to UTF-8 when possible and falls back to ASCII Circle/Braille frames so Windows PowerShell 5.1 no longer draws `?` for Unicode spinners
- `build.ps1` retries PSScriptAnalyzer when it hits the known transient null-reference failure

## [1.5.0] - 2026-11-12

### Added
- `Open-PstTuiFunctionSelector` — cross-platform interactive console TUI for selecting and running template functions (replaces incomplete `Open-PstGuiFunctionSelector`)
- Compatibility alias `Open-PstGuiFunctionSelector` is exported through `AliasesToExport` and invokes `Open-PstTuiFunctionSelector`
- `tests/Unit/Open-PstTuiFunctionSelector.Tests.ps1` — Pester unit tests covering the automation-mode guard, empty function list, quit handling, invalid input, valid selection, mandatory-param validation, Complexity/generator behaviour, and the compatibility alias

### Changed
- `Open-PstGuiFunctionSelector` renamed to `Open-PstTuiFunctionSelector`; WPF/XAML dependency removed entirely — works on Windows, Linux, and macOS with no GUI stack
- `Get-PstPublicFunction` fully rewritten: now scans the Public directory, reads comment-based help synopsis, and returns sorted `PSCustomObject[]` (was a non-functional stub)
- Module manifest `FunctionsToExport` updated from `Open-PstGuiFunctionSelector` → `Open-PstTuiFunctionSelector`
- `docs/LINUX-SETUP.md`: replaced WPF limitation note with confirmation that TUI works in any interactive terminal on Linux
- `docs/README.md`, `docs/TESTING-GUIDE.md`: updated function references from GUI to TUI
- TUI Complexity prompts on `New-PstFunction`, `New-PstScript`, and `New-PstModule` accept `Basic`, `Standard`, or `Advanced`. A value is applied with `-UseGenerator` and `-Complexity`. Pressing Enter keeps template mode.
- CI runs the full test matrix on pull requests into `dev` as well as `main` (Windows PowerShell 5.1 and 7.x, Ubuntu, and macOS). The security scan stays limited to `main`.
- TUI prompts only for parameters the selected command defines (`Synopsis` on functions and scripts; `OutputPath` and `Description` prompts removed). `New-PstModuleManifest` is excluded from the menu so a default run cannot rewrite this module's own files.
- Release workflow keeps authored release notes, requires the tag or dispatched version to match manifest `ModuleVersion`, and runs only from `main`. Workflow token permissions are limited to what each job needs.

### Fixed
- TUI Complexity choices are applied. Template mode ignores `-Complexity` and uses `-ComplexityLevel`, so the selector now switches to the generator when a Complexity value is entered.
- Invalid Complexity input is rejected with a warning and the prompt is shown again, instead of being passed through to the cmdlet.

### Removed
- Orphaned WPF layout `src/MyPowerShellTemplates/Resources/XAML/PstFunctionSelector.xaml` (the selector no longer loads XAML)

## [1.4.1] - 2026-04-09

### Added
- Linux setup guide in `docs/LINUX-SETUP.md`
- Version control flow guide in `docs/VERSION-CONTROL-FLOW.md`
- Root `README.md` restored for standard GitHub project layout

### Changed
- Converted documentation wiki-style links to GitHub-compatible Markdown links
- Normalized CI test matrix labels to match PowerShell runtime coverage (`7.x`)
- Improved CI analyzer stability with retry logic for transient ScriptAnalyzer null-reference failures

### Fixed
- Cross-platform path consistency across tests and documentation examples
- Test cleanup safety guidance and patterns to avoid repository-root artifact deletion

### Removed
- Obsolete `Get-TestClean.ps1` from repository root

## [1.4.0] - 2025-12-03

### Added
- **Intelligent Code Generation System** (Epic #7): Dynamic code generation based on complexity levels
  - New `-UseGenerator` switch for `New-PstFunction`, `New-PstScript`, and `New-PstModule`
  - New `-Complexity` parameter with values: Basic, Standard, Advanced
  - New `-Parameters` parameter accepting string arrays or hashtables with full type definitions
  - New `-Synopsis`, `-Description`, `-Examples`, `-Notes`, `-Author` parameters for customization
  
- **Code Builder Components** (9 new private functions):
  - `Get-PstComplexitySchema`: Central complexity level definitions
  - `Get-PstComplexityFeatures`: Feature lookup by complexity and type
  - `ConvertTo-PstParameterDefinition`: Normalizes parameter input formats
  - `Get-PstApprovedVerb`: Validates PowerShell approved verbs
  - `New-PstCommentBasedHelp`: Generates help blocks by complexity
  - `New-PstParameterBlock`: Generates param() blocks with validation
  - `New-PstFunctionSignature`: Generates function declarations
  - `New-PstBeginBlock`, `New-PstProcessBlock`, `New-PstEndBlock`: Block generators

- **Content Generators**:
  - `New-PstGeneratedCode`: Main orchestrator for function generation
  - `New-PstScriptContent`: Complete script content by complexity
  - `New-PstModuleRootContent`: Module .psm1 file content by complexity

- **Comprehensive Test Suite**: 193 new unit tests for generator components
  - Total module test count: 273 tests, all passing

- **Documentation**: New INTELLIGENT-CODE-GENERATION.md guide

### Changed
- `New-PstFunction`: Now supports both template mode (default) and generator mode
- `New-PstScript`: Now supports both template mode (default) and generator mode  
- `New-PstModule`: Now supports generator mode for .psm1 file content
- Complexity level mapping: Basic→Basic, Moderate→Standard, Complex→Advanced

### Fixed
- `ConvertTo-PstParameterDefinition`: Added ValidationSet property support
- `New-PstParameterBlock`: Added ValidateSet attribute generation for Standard/Advanced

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
- [Contributing Guide](CONTRIBUTING.md)
- [Public readiness](docs/PUBLIC-READINESS.md)
- [Security policy](SECURITY.md)