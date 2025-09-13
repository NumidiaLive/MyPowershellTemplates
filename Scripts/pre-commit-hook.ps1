#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Quick pre-commit hook for MyPowerShellTemplates

.DESCRIPTION
    A lightweight version of the pre-commit validation that runs essential checks quickly.
    This is designed to be used as a Git pre-commit hook.

.NOTES
    This script runs a subset of checks to balance speed with quality assurance.
#>

[CmdletBinding()]
param()

# Run quick validation
$scriptPath = Join-Path $PSScriptRoot "Test-PreCommit.ps1"

if (Test-Path $scriptPath) {
    Write-Host "🔍 Running pre-commit validation..." -ForegroundColor Cyan
    
    # Run with quick mode for faster feedback
    & $scriptPath -Quick -Verbose:$false
    
    $exitCode = $LASTEXITCODE
    
    if ($exitCode -eq 0) {
        Write-Host "✅ Pre-commit checks passed!" -ForegroundColor Green
    } else {
        Write-Host "❌ Pre-commit checks failed!" -ForegroundColor Red
        Write-Host "Run 'scripts\Test-PreCommit.ps1 -Verbose' for detailed information." -ForegroundColor Yellow
    }
    
    exit $exitCode
} else {
    Write-Host "❌ Pre-commit script not found: $scriptPath" -ForegroundColor Red
    exit 1
}