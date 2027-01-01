# MyPowerShellTemplates Documentation

Welcome to the MyPowerShellTemplates documentation hub. This project provides a comprehensive toolkit for PowerShell development, focusing on template generation, module scaffolding, and development best practices.

## 📋 Table of Contents

- [COMMAND-REFERENCE](COMMAND-REFERENCE.md) - Public commands, parameters, and examples
- [INTELLIGENT-CODE-GENERATION](INTELLIGENT-CODE-GENERATION.md) - Intelligent code generation system
- [LINUX-SETUP](LINUX-SETUP.md) - Linux system install and first-run test prep
- [INTERACTIVE-TUI](INTERACTIVE-TUI.md) - Retro keyboard-driven TUI examples for PowerShell 5.1 and 7.2+
- [TUI-DEVELOPMENT](TUI-DEVELOPMENT.md) - Showcase, TUI script generation, and end-to-end testing
- [TUI-RENDERING](TUI-RENDERING.md) - Fullscreen versus inline drawing, trade-offs, and benchmarks
- [INLINE-GALLERY](INLINE-GALLERY.md) - Every inline showcase demo and a copy-paste snippet
- [COMPATIBILITY](COMPATIBILITY.md) - SemVer promise and RequiredModule pinning for the UI API
- [MIGRATION-2.0](MIGRATION-2.0.md) - Breaking changes when moving from 1.x to 2.0.0
- [POWERSHELL-COMPLEXITY-LEVELS](POWERSHELL-COMPLEXITY-LEVELS.md) - Complexity levels and patterns
- [PROJECT-RESTRUCTURE-PLAN](PROJECT-RESTRUCTURE-PLAN.md) - Complete restructuring plan and roadmap
- [TESTING-GUIDE](TESTING-GUIDE.md) - Testing standards and Pester integration
- [RELEASE-GUIDE](RELEASE-GUIDE.md) - Release process documentation
- [RELEASE-STATUS](RELEASE-STATUS.md) - Current release readiness snapshot
- [PUBLIC-READINESS](PUBLIC-READINESS.md) - Owner-only GitHub settings before going public
- [BRANCH-PROTECTION](BRANCH-PROTECTION.md) - Branch rules, merge settings, and troubleshooting
- [VERSION-CONTROL-FLOW](VERSION-CONTROL-FLOW.md) - Branching, PR, and merge strategy
- [SECURITY](../SECURITY.md) - Supported versions and private vulnerability reporting

## 🎯 Quick Start

### Installation
```powershell
Import-Module ./src/MyPowerShellTemplates/MyPowerShellTemplates.psd1
```

### Basic Usage (Template Mode)
```powershell
# Create a new PowerShell function from template
New-PstFunction -Verb Get -Noun UserData

# Create a new module from template
New-PstModule -Path "./modules/MyNewModule"

# Open the TUI selector (cross-platform console menu)
Open-PstTuiFunctionSelector

# List showcase demos, then scaffold a TUI script
Show-PstTuiShowcase -ListDemos
New-PstTuiScript -Name BuildMenu -Template Basic -PSVersion 5.1
```

### Intelligent Code Generation (New!)
```powershell
# Generate a function with Standard complexity
New-PstFunction -Verb Get -Noun UserData -UseGenerator -Complexity Standard

# Generate with custom parameters
New-PstFunction -Verb Set -Noun Configuration -UseGenerator -Complexity Advanced `
    -Parameters @(
        @{ Name = "Path"; Type = "string"; Mandatory = $true }
        @{ Name = "Value"; Type = "object" }
    ) `
    -Synopsis "Updates configuration settings"

# Generate a production-ready script
New-PstScript -Name "Deploy-App" -UseGenerator -Complexity Standard

# Generate module with advanced .psm1
New-PstModule -Path "./modules/MyModule" -UseGenerator -Complexity Advanced
```

## 🏗️ Project Structure

```
MyPowerShellTemplates/
├── 📁 src/                    # Source code
├── 📁 docs/                   # Documentation (you are here)
├── 📁 tests/                  # Pester tests
├── 📁 build/                  # Build output
├── 📁 scripts/                # Build and utility scripts
└── 📁 .github/                # GitHub workflows and configs
```

## 🔗 Key Topics

### Development
- #powershell #development #templates
- See [../CONTRIBUTING.md](../CONTRIBUTING.md) for standards and workflow.

### Testing
- #testing #pester #quality-assurance
- See [TESTING-GUIDE.md](TESTING-GUIDE.md) for test practices and analyzer usage.

### Templates
- #templates #scaffolding #automation
- See [INTELLIGENT-CODE-GENERATION.md](INTELLIGENT-CODE-GENERATION.md) for template and generator behavior.

### Documentation
- #documentation #obsidian #help
- See [RELEASE-GUIDE.md](RELEASE-GUIDE.md) and [TESTING-GUIDE.md](TESTING-GUIDE.md).

## Public commands

See [COMMAND-REFERENCE.md](COMMAND-REFERENCE.md) for every exported function and parameter.

- `New-PstFunction` — templates, generator, or `-Template Tui|InteractiveTui|InlineTui`
- `New-PstScript` — script templates or generator
- `New-PstTuiScript` — self-contained TUI scripts, including `-Template Inline`
- `New-PstModule` / `New-PstModuleManifest` — module scaffolding
- `Open-PstTuiFunctionSelector` — numbered template menu
- `Show-PstTuiShowcase` — widget gallery (`-Style`, `-Mode`, `-Demo`, `-ListDemos`, `-Ascii`)
- `Read-PstInlineMenu` / `Read-PstInlineRadio` / `Read-PstInlineCheckbox` / `Read-PstInlineConfirm` / `Read-PstInlineInput` — inline prompts
- `Write-PstInlineSpinner` / `Write-PstInlineProgress` / `Show-PstInlineTable` / `Show-PstInlineMessage` — inline display widgets
- `Measure-PstTuiRender` — fullscreen versus inline benchmark
- `Get-PstUiCapability` / `Read-PstUiMenu` / `Read-PstUiCheckbox` / `Read-PstUiConfirm` — display-mode UI API
- `Show-PstUiList` / `Show-PstUiTable` / `Write-PstUiSpinner` / `Write-PstUiProgress` — display-mode output helpers
- `Get-PstAutomationMode` / `Set-PstAutomationMode` — automation detection

## 🔄 Recent Updates

- **2026-12-30**: 1.6.0 TUI showcase, script generators, and flicker-free rendering
- **2025-12-03**: Intelligent Code Generation system released (Epic #7)
  - New `-UseGenerator` switch for dynamic code generation
  - Three complexity levels: Basic, Standard, Advanced
  - 193 new Pester tests for generator components
- **2025-09-10**: Project restructuring initiated
- **2025-09-10**: Obsidian documentation system implemented
- **2025-09-10**: GitHub Copilot instructions created

## 🤝 Contributing

See [../CONTRIBUTING.md](../CONTRIBUTING.md) for detailed contribution guidelines.

## 📞 Support

For questions and support:
- Create an issue in the GitHub repository
- Review troubleshooting guidance in [TESTING-GUIDE.md](TESTING-GUIDE.md)

---

*Documentation uses standard Markdown links for GitHub compatibility.*
