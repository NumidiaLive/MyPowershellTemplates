<#
.SYNOPSIS
    Prepares a new release of MyPowerShellTemplates module.

.DESCRIPTION
    This script automates the release preparation process.

.PARAMETER Version
    Specific version to set.

.PARAMETER BumpType
    The type of version bump: Major, Minor, or Patch.

.PARAMETER SkipTests
    Skip running tests.

.PARAMETER WhatIf
    Show what would be done without making changes.

.EXAMPLE
    .\New-Release-Simple.ps1 -Version "1.0.0"
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Specific')]
    [ValidatePattern('^\d+\.\d+\.\d+(-[\w\d.-]+)?$')]
    [string]$Version,
    
    [Parameter(Mandatory = $true, ParameterSetName = 'Bump')]
    [ValidateSet('Major', 'Minor', 'Patch')]
    [string]$BumpType,
    
    [Parameter()]
    [switch]$SkipTests,
    
    [Parameter()]
    [switch]$WhatIf
)

$ErrorActionPreference = 'Stop'

try {
    Write-Host "🚀 MyPowerShellTemplates Release Preparation" -ForegroundColor Cyan
    Write-Host "============================================" -ForegroundColor Cyan
    
    # Define paths
    $rootPath = Split-Path -Parent $PSScriptRoot
    $manifestPath = Join-Path $rootPath "src\MyPowerShellTemplates\MyPowerShellTemplates.psd1"
    
    Write-Host "`n📋 Step 1: Determining version..." -ForegroundColor Green
    
    # Get current version
    if (-not (Test-Path $manifestPath)) {
        throw "Module manifest not found: $manifestPath"
    }
    
    $manifest = Import-PowerShellDataFile -Path $manifestPath
    $currentVersion = [version]$manifest.ModuleVersion
    Write-Host "  Current version: $currentVersion" -ForegroundColor White
    
    # Calculate new version
    if ($PSCmdlet.ParameterSetName -eq 'Bump') {
        switch ($BumpType) {
            'Major' { $newVersion = [version]::new($currentVersion.Major + 1, 0, 0) }
            'Minor' { $newVersion = [version]::new($currentVersion.Major, $currentVersion.Minor + 1, 0) }
            'Patch' { $newVersion = [version]::new($currentVersion.Major, $currentVersion.Minor, $currentVersion.Build + 1) }
        }
        $newVersionString = $newVersion.ToString()
    } else {
        $newVersionString = $Version
    }
    
    Write-Host "  New version: $newVersionString" -ForegroundColor Green
    
    # Step 2: Run tests if not skipped
    if (-not $SkipTests) {
        Write-Host "`n🧪 Step 2: Running validation..." -ForegroundColor Green
        
        # Basic test - try to import the module
        try {
            Import-Module $manifestPath -Force -ErrorAction Stop
            $testModule = Get-Module -Name MyPowerShellTemplates
            Write-Host "  ✅ Module imports successfully" -ForegroundColor Green
            Write-Host "  📦 Functions: $($testModule.ExportedFunctions.Count)" -ForegroundColor White
        } catch {
            Write-Host "  ❌ Module import failed: $_" -ForegroundColor Red
            throw "Module validation failed"
        }
    } else {
        Write-Host "`n⚠️  Step 2: Skipping tests" -ForegroundColor Yellow
    }
    
    # Step 3: Update manifest
    Write-Host "`n📝 Step 3: Updating module manifest..." -ForegroundColor Green
    
    if ($PSCmdlet.ShouldProcess($manifestPath, "Update module version to $newVersionString")) {
        $manifestContent = Get-Content -Path $manifestPath -Raw
        $manifestContent = $manifestContent -replace "ModuleVersion\s*=\s*'[^']*'", "ModuleVersion     = '$newVersionString'"
        Set-Content -Path $manifestPath -Value $manifestContent -Encoding UTF8
        Write-Host "  ✅ Module version updated to $newVersionString" -ForegroundColor Green
    }
    
    # Step 4: Test updated module
    Write-Host "`n🔍 Step 4: Testing updated module..." -ForegroundColor Green
    
    try {
        Import-Module $manifestPath -Force -ErrorAction Stop
        $module = Get-Module -Name MyPowerShellTemplates
        Write-Host "  ✅ Updated module imports successfully" -ForegroundColor Green
        Write-Host "  📦 Version: $($module.Version)" -ForegroundColor White
        Write-Host "  📦 Functions: $($module.ExportedFunctions.Count)" -ForegroundColor White
    } catch {
        Write-Host "  ❌ Updated module import failed: $_" -ForegroundColor Red
        throw "Updated module validation failed"
    }
    
    Write-Host "`n🎉 Release preparation completed successfully!" -ForegroundColor Green
    Write-Host "Version: $newVersionString" -ForegroundColor White
    
    Write-Host "`n📋 Next steps:" -ForegroundColor White
    Write-Host "  1. Review the changes" -ForegroundColor Gray
    Write-Host "  2. Commit and create tag: git tag v$newVersionString" -ForegroundColor Gray
    Write-Host "  3. Push to trigger release: git push origin main --tags" -ForegroundColor Gray
    
} catch {
    Write-Host "`n❌ Release preparation failed!" -ForegroundColor Red
    Write-Host "Error: $_" -ForegroundColor Red
    throw
}

Write-Host "`n✨ Release script completed." -ForegroundColor Cyan