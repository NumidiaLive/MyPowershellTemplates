# MyPowerShellTemplates Documentation

Welcome to the MyPowerShellTemplates documentation hub. This project provides a comprehensive toolkit for PowerShell development, focusing on template generation, module scaffolding, and development best practices.

## 📋 Table of Contents

- [[PROJECT-RESTRUCTURE-PLAN]] - Complete restructuring plan and roadmap
- [[API-Documentation]] - Function and module API reference  
- [[User-Guide]] - Getting started and usage examples
- [[Development-Guide]] - Contributing and development workflow
- [[Testing-Guide]] - Testing standards and Pester integration
- [[Template-System]] - Template creation and management

## 🎯 Quick Start

### Installation
```powershell
Import-Module .\src\MyPowerShellTemplates\MyPowerShellTemplates.psd1
```

### Basic Usage
```powershell
# Create a new PowerShell function
New-PstFunction -Verb Get -Noun UserData

# Create a new module
New-PstModule -ModuleName "MyNewModule"

# Open the GUI selector
Open-PstGuiFunctionSelector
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
