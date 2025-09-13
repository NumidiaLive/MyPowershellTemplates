@echo off
REM Pre-commit validation batch script for Windows users
REM This runs the PowerShell pre-commit validation script

echo Running pre-commit validation...

powershell.exe -ExecutionPolicy Bypass -File "%~dp0Test-PreCommit.ps1" -Quick

if %ERRORLEVEL% EQU 0 (
    echo ✅ Pre-commit checks passed!
    exit /b 0
) else (
    echo ❌ Pre-commit checks failed!
    echo Run 'powershell -File scripts\Test-PreCommit.ps1 -Verbose' for details
    exit /b 1
)