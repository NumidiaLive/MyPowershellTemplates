param(
    [string]$Version = "1.0.0"
)

Write-Host "Testing basic functionality..." -ForegroundColor Green

# Test 1: Check current location
Write-Host "Current location: $(Get-Location)" -ForegroundColor White

# Test 2: Check if manifest exists
$rootPath = Split-Path -Parent $PSScriptRoot
$manifestPath = Join-Path (Join-Path (Join-Path $rootPath "src") "MyPowerShellTemplates") "MyPowerShellTemplates.psd1"

Write-Host "Manifest path: $manifestPath" -ForegroundColor White

if (Test-Path $manifestPath) {
    Write-Host "✅ Manifest file found" -ForegroundColor Green
    
    # Test 3: Try to read current version
    try {
        $manifest = Import-PowerShellDataFile -Path $manifestPath
        $currentVersion = $manifest.ModuleVersion
        Write-Host "✅ Current version: $currentVersion" -ForegroundColor Green
        
        # Test 4: Try to import module
        Import-Module $manifestPath -Force
        $module = Get-Module -Name MyPowerShellTemplates
        Write-Host "✅ Module imported successfully" -ForegroundColor Green
        Write-Host "   Version: $($module.Version)" -ForegroundColor White
        Write-Host "   Functions: $($module.ExportedFunctions.Count)" -ForegroundColor White
        
    } catch {
        Write-Host "❌ Error: $_" -ForegroundColor Red
    }
} else {
    Write-Host "❌ Manifest file not found" -ForegroundColor Red
}

Write-Host "✅ Test completed" -ForegroundColor Green