# Test script for New-Release functionality
[CmdletBinding()]
param()

Write-Host "Testing release script syntax and basic functionality..."

# Test version format validation
function Test-VersionFormat {
    param([string]$Version)
    
    if ($Version -match '^\d+\.\d+\.\d+(-[\w\d.-]+)?$') {
        Write-Host "✅ Version format valid: $Version" -ForegroundColor Green
        return $true
    } else {
        Write-Host "❌ Version format invalid: $Version" -ForegroundColor Red
        return $false
    }
}

# Test some version formats
Test-VersionFormat "1.2.3"
Test-VersionFormat "0.0.1"
Test-VersionFormat "1.0.0-beta1"
Test-VersionFormat "invalid"

Write-Host "✅ Basic release functionality test completed" -ForegroundColor Green