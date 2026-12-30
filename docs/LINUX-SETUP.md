# Linux Setup and First-Run Testing

#linux #powershell #testing #onboarding

## Overview

This guide documents system-wide PowerShell installation on Linux and the recommended first-run testing flow for this repository.

## Supported Linux Targets

- Ubuntu and Debian-based distributions (including Pop!_OS)
- Fedora, RHEL, Rocky, AlmaLinux
- openSUSE and SLES
- Arch Linux

PowerShell 7.x is required on Linux.

## System-Wide Installation (Recommended)

### Ubuntu / Debian / Pop!_OS

```bash
sudo apt-get update
sudo apt-get install -y wget apt-transport-https software-properties-common ca-certificates gnupg
wget -q https://packages.microsoft.com/config/ubuntu/24.04/packages-microsoft-prod.deb -O /tmp/packages-microsoft-prod.deb
sudo dpkg -i /tmp/packages-microsoft-prod.deb
rm -f /tmp/packages-microsoft-prod.deb
sudo apt-get update
sudo apt-get install -y powershell
pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion'
```

If you are on Ubuntu 22.04, replace 24.04 in the Microsoft package URL with 22.04.

### Fedora / RHEL / Rocky / AlmaLinux

```bash
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
sudo sh -c 'echo -e "[packages-microsoft-com-prod]\nname=packages-microsoft-com-prod\nbaseurl=https://packages.microsoft.com/yumrepos/microsoft-rhel8.0-prod\nenabled=1\ngpgcheck=1\ngpgkey=https://packages.microsoft.com/keys/microsoft.asc" > /etc/yum.repos.d/microsoft.repo'
sudo dnf install -y powershell
pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion'
```

### openSUSE / SLES

```bash
sudo rpm --import https://packages.microsoft.com/keys/microsoft.asc
sudo zypper addrepo https://packages.microsoft.com/yumrepos/microsoft-opensuse15-prod microsoft
sudo zypper refresh
sudo zypper install -y powershell
pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion'
```

### Arch Linux

Install from AUR using your preferred helper, then verify:

```bash
pwsh -NoLogo -NoProfile -Command '$PSVersionTable.PSVersion'
```

## Repository First-Run Setup

Run these commands from repository root:

```powershell
Set-PSRepository -Name PSGallery -InstallationPolicy Trusted
Install-Module Pester -Scope CurrentUser -Force -SkipPublisherCheck
Install-Module PSScriptAnalyzer -Scope CurrentUser -Force
Get-Module Pester,PSScriptAnalyzer -ListAvailable | Select-Object Name,Version,Path
```

## First Test Sequence

```powershell
./Scripts/Test-Basic.ps1
./build.ps1 -Task Test
./build.ps1 -Task Analyze
```

If the VS Code terminal becomes unresponsive during tests, rerun with reduced output:

```powershell
./build.ps1 -Task Test -TestOutputVerbosity None
```

Use detailed verbosity only for troubleshooting:

```powershell
./build.ps1 -Task Test -TestOutputVerbosity Detailed
```

## Expected Outcome

- Smoke test passes and module imports correctly
- Test task runs successfully
- Analyze task may report warnings but should complete

## Linux Notes

- Linux file systems are case-sensitive. Keep file and folder names exact.
- Prefer Join-Path in tests and scripts over hardcoded separators.
- The function selector uses a pure console TUI (`Open-PstTuiFunctionSelector`) and works in any interactive terminal on Linux.
- `Show-PstTuiShowcase` also needs an interactive TTY. Use `Show-PstTuiShowcase -ListDemos` in redirected or CI sessions.
