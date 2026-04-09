# MyPowerShellTemplates Documentation

Welcome to the MyPowerShellTemplates documentation hub. This project provides a comprehensive toolkit for PowerShell development, focusing on template generation, module scaffolding, and development best practices.

## 📋 Table of Contents

- [[INTELLIGENT-CODE-GENERATION]] - **NEW!** Intelligent code generation system
- [[LINUX-SETUP]] - Linux system install and first-run test prep
- [[POWERSHELL-COMPLEXITY-LEVELS]] - Complexity levels and patterns
- [[PROJECT-RESTRUCTURE-PLAN]] - Complete restructuring plan and roadmap
- [[TESTING-GUIDE]] - Testing standards and Pester integration
- [[RELEASE-GUIDE]] - Release process documentation
- [[VERSION-CONTROL-FLOW]] - Branching, PR, and merge strategy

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

# Open the GUI selector
Open-PstGuiFunctionSelector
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
- [[PowerShell Best Practices]]
- [[Module Development Standards]]
- [[Code Quality Guidelines]]

### Testing
- #testing #pester #quality-assurance
- [[Pester Testing Framework]]
- [[PSScriptAnalyzer Integration]]
- [[Test Coverage Requirements]]

### Templates
- #templates #scaffolding #automation
- [[Function Templates]]
- [[Module Templates]]
- [[Script Templates]]
- [[XAML Templates]]

### Documentation
- #documentation #obsidian #help
- [[Help Documentation Standards]]
- [[Comment-Based Help]]
- [[Example Documentation]]

## 🔄 Recent Updates

- **2025-12-03**: Intelligent Code Generation system released (Epic #7)
  - New `-UseGenerator` switch for dynamic code generation
  - Three complexity levels: Basic, Standard, Advanced
  - 193 new Pester tests for generator components
- **2025-09-10**: Project restructuring initiated
- **2025-09-10**: Obsidian documentation system implemented
- **2025-09-10**: GitHub Copilot instructions created

## 🤝 Contributing

See [[CONTRIBUTING]] for detailed contribution guidelines.

## 📞 Support

For questions and support:
- Create an issue in the GitHub repository
- Check the [[FAQ]] section
- Review [[Troubleshooting]] guides

---

*This documentation is maintained using Obsidian. Use the graph view to explore relationships between topics.*
