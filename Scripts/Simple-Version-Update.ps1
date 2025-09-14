param(
    [string]$Version = "1.0.0"
)

$ErrorActionPreference = "Stop"

Write-Output "Updating MyPowerShellTemplates to version $Version"

# Get manifest path
$rootPath = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path $rootPath "src\MyPowerShellTemplates\MyPowerShellTemplates.psd1"

# Read and update manifest
$content = Get-Content -Path $manifestPath -Raw
$newContent = $content -replace "ModuleVersion\s*=\s*'[^']*'", "ModuleVersion     = '$Version'"

# Save updated content
Set-Content -Path $manifestPath -Value $newContent -Encoding UTF8

Write-Output "Version updated to $Version"

# Test import
Import-Module $manifestPath -Force
$module = Get-Module MyPowerShellTemplates
Write-Output "Module version: $($module.Version)"
Write-Output "Functions: $($module.ExportedFunctions.Count)"
Write-Output "SUCCESS: Module updated and tested"