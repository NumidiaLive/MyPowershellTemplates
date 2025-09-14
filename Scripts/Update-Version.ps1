param(
    [Parameter(Mandatory=$true)]
    [string]$Version
)

Write-Host "🚀 Simple Version Update Script" -ForegroundColor Cyan

# Validate version format
if ($Version -notmatch '^\d+\.\d+\.\d+(-[\w\d.-]+)?$') {
    Write-Host "❌ Invalid version format: $Version" -ForegroundColor Red
    Write-Host "Expected format: X.Y.Z or X.Y.Z-prerelease" -ForegroundColor Yellow
    exit 1
}

try {
    # Get paths
    $rootPath = Split-Path -Parent $PSScriptRoot
    $manifestPath = Join-Path $rootPath "src\MyPowerShellTemplates\MyPowerShellTemplates.psd1"
    
    Write-Host "📋 Current manifest: $manifestPath" -ForegroundColor White
    
    # Read current version
    $manifest = Import-PowerShellDataFile -Path $manifestPath
    $currentVersion = $manifest.ModuleVersion
    
    Write-Host "📦 Current version: $currentVersion" -ForegroundColor White
    Write-Host "📦 New version: $Version" -ForegroundColor Green
    
    # Update the manifest file
    $manifestContent = Get-Content -Path $manifestPath -Raw
    $updatedContent = $manifestContent -replace "ModuleVersion\s*=\s*'[^']*'", "ModuleVersion     = '$Version'"
    
    # Write back to file
    Set-Content -Path $manifestPath -Value $updatedContent -Encoding UTF8
    Write-Host "✅ Version updated in manifest" -ForegroundColor Green
    
    # Verify the update worked
    $updatedManifest = Import-PowerShellDataFile -Path $manifestPath
    $updatedVersion = $updatedManifest.ModuleVersion
    
    if ($updatedVersion -eq $Version) {
        Write-Host "✅ Verification successful - version is now $updatedVersion" -ForegroundColor Green
    } else {
        Write-Host "❌ Verification failed - expected $Version, got $updatedVersion" -ForegroundColor Red
        exit 1
    }
    
    # Test module import
    Import-Module $manifestPath -Force
    $module = Get-Module -Name MyPowerShellTemplates
    
    Write-Host "✅ Module import test successful" -ForegroundColor Green
    Write-Host "   Version: $($module.Version)" -ForegroundColor White
    Write-Host "   Functions: $($module.ExportedFunctions.Count)" -ForegroundColor White
    
    Write-Host "`n🎉 Version update completed successfully!" -ForegroundColor Green
    Write-Host "Next steps:" -ForegroundColor White
    Write-Host "  1. git add ." -ForegroundColor Gray
    Write-Host "  2. git commit -m 'chore: bump version to $Version'" -ForegroundColor Gray
    Write-Host "  3. git tag v$Version" -ForegroundColor Gray
    Write-Host "  4. git push origin main --tags" -ForegroundColor Gray
    
} catch {
    Write-Host "❌ Error occurred: $_" -ForegroundColor Red
    exit 1
}