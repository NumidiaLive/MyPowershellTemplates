#!/usr/bin/env pwsh
<#
.SYNOPSIS
    Build script for MyPowerShellTemplates project

.DESCRIPTION
    This script provides a comprehensive build process for the MyPowerShellTemplates project,
    including testing, code analysis, documentation generation, and module packaging.

.PARAMETER Task
    The build task to execute. Default is 'Build'.

.PARAMETER Configuration
    The build configuration (Debug/Release). Default is 'Debug'.

.PARAMETER OutputPath
    The output path for build artifacts. Default is 'build'.

.PARAMETER SkipTests
    Skip running tests during the build process.

.PARAMETER SkipAnalysis
    Skip PSScriptAnalyzer code analysis.

.PARAMETER TestOutputVerbosity
    Controls Pester console output verbosity. Use 'Normal' for local runs to avoid
    overwhelming terminal output; use 'Detailed' or 'Diagnostic' only when troubleshooting.

.EXAMPLE
    .\build.ps1
    Runs the default build task with Debug configuration

.EXAMPLE
    .\build.ps1 -Task Release -Configuration Release
    Runs a release build with optimizations

.EXAMPLE
    .\build.ps1 -Task Test
    Runs only the test suite

.EXAMPLE
    .\build.ps1 -Task Test -TestOutputVerbosity None
    Runs tests with minimal console output while still writing test result artifacts

.NOTES
    Version:        1.0
    Author:         MyPowerShellTemplates Team
    Creation Date:  2025-09-10
    Purpose/Change: Initial build script implementation
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet('Build', 'Test', 'Analyze', 'Clean', 'Release', 'Documentation')]
    [string]$Task = 'Build',
    
    [Parameter()]
    [ValidateSet('Debug', 'Release')]
    [string]$Configuration = 'Debug',
    
    [Parameter()]
    [string]$OutputPath = 'build',
    
    [Parameter()]
    [switch]$SkipTests,
    
    [Parameter()]
    [switch]$SkipAnalysis,

    [Parameter()]
    [ValidateSet('None', 'Normal', 'Detailed', 'Diagnostic')]
    [string]$TestOutputVerbosity = 'Normal',
    
    [Parameter()]
    [switch]$Force
)

#region Helper Functions

function Write-BuildLog {
    param(
        [string]$Message,
        [ValidateSet('Info', 'Warning', 'Error', 'Success')]
        [string]$Level = 'Info'
    )
    
    $timestamp = Get-Date -Format 'yyyy-MM-dd HH:mm:ss'
    $colorMap = @{
        'Info'    = 'White'
        'Warning' = 'Yellow'
        'Error'   = 'Red'
        'Success' = 'Green'
    }
    
    Write-Host "[$timestamp] [$Level] $Message" -ForegroundColor $colorMap[$Level]
}

function Test-BuildPrerequisites {
    Write-BuildLog "Checking build prerequisites..."
    
    $modules = @('Pester', 'PSScriptAnalyzer')
    $missingModules = @()
    
    foreach ($module in $modules) {
        if (-not (Get-Module -Name $module -ListAvailable)) {
            $missingModules += $module
            Write-BuildLog "Missing required module: $module" -Level Warning
        }
    }
    
    if ($missingModules.Count -gt 0) {
        Write-BuildLog "Installing missing modules..." -Level Info
        foreach ($module in $missingModules) {
            try {
                Install-Module -Name $module -Force -Scope CurrentUser
                Write-BuildLog "Installed module: $module" -Level Success
            }
            catch {
                Write-BuildLog "Failed to install module: $module - $($_.Exception.Message)" -Level Error
                throw
            }
        }
    }
    
    Write-BuildLog "Prerequisites check completed" -Level Success
}

function Invoke-BuildClean {
    Write-BuildLog "Cleaning build artifacts..."
    
    $pathsToClean = @(
        $OutputPath,
        'temp',
        'TestResults*.xml',
        'coverage*.xml',
        '*.nupkg'
    )
    
    foreach ($path in $pathsToClean) {
        if (Test-Path $path) {
            Remove-Item -Path $path -Recurse -Force -ErrorAction SilentlyContinue
            Write-BuildLog "Cleaned: $path"
        }
    }
    
    Write-BuildLog "Clean completed" -Level Success
}

function Invoke-BuildCopy {
    Write-BuildLog "Copying source files to build directory..."
    
    if (-not (Test-Path $OutputPath)) {
        New-Item -Path $OutputPath -ItemType Directory -Force | Out-Null
    }
    
    # Copy module source
    $sourceModule = "src\MyPowerShellTemplates"
    $targetModule = "$OutputPath\MyPowerShellTemplates"
    
    if (Test-Path $sourceModule) {
        Copy-Item -Path $sourceModule -Destination $targetModule -Recurse -Force
        Write-BuildLog "Copied module source to build directory"
    } else {
        throw "Source module not found: $sourceModule"
    }
    
    # Copy additional files if needed
    $additionalFiles = @('README.md', 'LICENSE', 'CHANGELOG.md')
    foreach ($file in $additionalFiles) {
        if (Test-Path $file) {
            Copy-Item -Path $file -Destination $OutputPath -Force
        }
    }
    
    Write-BuildLog "Source copy completed" -Level Success
}

function Invoke-BuildTest {
    if ($SkipTests) {
        Write-BuildLog "Skipping tests (SkipTests parameter specified)" -Level Warning
        return
    }
    
    Write-BuildLog "Running Pester tests..."
    
    if (-not (Test-Path 'tests')) {
        Write-BuildLog "No tests directory found, skipping tests" -Level Warning
        return
    }
    
    try {
        # Import Pester module
        Import-Module Pester -Force
        
        # Configure Pester
        $pesterConfig = New-PesterConfiguration
        $pesterConfig.Run.Path = './tests'
        $pesterConfig.Run.PassThru = $true
        $pesterConfig.CodeCoverage.Enabled = $true
        
        # Build explicit list of PowerShell files for code coverage
        $coverageFiles = @()
        $srcPath = './src/MyPowerShellTemplates'
        if (Test-Path "$srcPath/Public") {
            $coverageFiles += Get-ChildItem -Path "$srcPath/Public/*.ps1" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
        }
        if (Test-Path "$srcPath/Private") {
            $coverageFiles += Get-ChildItem -Path "$srcPath/Private/*.ps1" -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName
        }
        
        if ($coverageFiles.Count -gt 0) {
            $pesterConfig.CodeCoverage.Path = $coverageFiles
        } else {
            # Fallback: disable code coverage if no files found
            Write-BuildLog "No PowerShell files found for code coverage, disabling coverage analysis" -Level Warning
            $pesterConfig.CodeCoverage.Enabled = $false
        }
        
        $pesterConfig.CodeCoverage.OutputPath = './coverage.xml'
        $pesterConfig.CodeCoverage.OutputFormat = 'JaCoCo'
        $pesterConfig.TestResult.Enabled = $true
        $pesterConfig.TestResult.OutputPath = './TestResults.xml'
        $pesterConfig.TestResult.OutputFormat = 'NUnitXml'
        $pesterConfig.Output.Verbosity = $TestOutputVerbosity
        
        # Run tests
        $testResults = Invoke-Pester -Configuration $pesterConfig
        
        # Check results
        if ($testResults.FailedCount -gt 0) {
            throw "Tests failed: $($testResults.FailedCount) failed out of $($testResults.TotalCount) total tests"
        }
        
        Write-BuildLog "Tests completed successfully: $($testResults.PassedCount)/$($testResults.TotalCount) passed" -Level Success
        
        # Report coverage
        if ($testResults.CodeCoverage) {
            $coveragePercent = [math]::Round(($testResults.CodeCoverage.CoveredPercent), 2)
            Write-BuildLog "Code coverage: $coveragePercent%" -Level Info
            
            if ($coveragePercent -lt 80) {
                Write-BuildLog "Code coverage below recommended threshold (80%)" -Level Warning
            }
        }
    }
    catch {
        Write-BuildLog "Test execution failed: $($_.Exception.Message)" -Level Error
        throw
    }
}

function Invoke-BuildAnalysis {
    if ($SkipAnalysis) {
        Write-BuildLog "Skipping code analysis (SkipAnalysis parameter specified)" -Level Warning
        return
    }
    
    Write-BuildLog "Running PSScriptAnalyzer..."
    
    try {
        Import-Module PSScriptAnalyzer -Force
        
        $analysisParams = @{
            Path     = './src'
            Recurse  = $true
            Settings = './PSScriptAnalyzerSettings.psd1'
        }
        
        $analysisResults = $null
        $maxAttempts = 3
        for ($attempt = 1; $attempt -le $maxAttempts; $attempt++) {
            try {
                $analysisResults = Invoke-ScriptAnalyzer @analysisParams -ErrorAction Stop
                break
            }
            catch {
                $isTransientNullRef = $_.Exception.Message -like '*Object reference not set to an instance of an object*'
                if ($isTransientNullRef -and $attempt -lt $maxAttempts) {
                    Write-BuildLog "PSScriptAnalyzer transient null reference on attempt $attempt/$maxAttempts. Retrying..." -Level Warning
                    Start-Sleep -Seconds 2
                    continue
                }
                throw
            }
        }
        
        if ($analysisResults) {
            # Group results by severity
            $groupedResults = $analysisResults | Group-Object Severity
            
            foreach ($group in $groupedResults) {
                $color = switch ($group.Name) {
                    'Error' { 'Red' }
                    'Warning' { 'Yellow' }
                    'Information' { 'Cyan' }
                    default { 'White' }
                }
                
                Write-Host "PSScriptAnalyzer $($group.Name) issues: $($group.Count)" -ForegroundColor $color
                
                foreach ($issue in $group.Group) {
                    Write-Host "  $($issue.ScriptName):$($issue.Line) - $($issue.RuleName): $($issue.Message)" -ForegroundColor $color
                }
            }
            
            # Fail build on errors
            $errorCount = ($analysisResults | Where-Object Severity -eq 'Error').Count
            if ($errorCount -gt 0) {
                throw "PSScriptAnalyzer found $errorCount error(s). Build failed."
            }
            
            $warningCount = ($analysisResults | Where-Object Severity -eq 'Warning').Count
            if ($warningCount -gt 0) {
                Write-BuildLog "PSScriptAnalyzer found $warningCount warning(s)" -Level Warning
            }
        } else {
            Write-BuildLog "PSScriptAnalyzer found no issues" -Level Success
        }
    }
    catch {
        Write-BuildLog "Code analysis failed: $($_.Exception.Message)" -Level Error
        throw
    }
}

function Invoke-BuildDocumentation {
    Write-BuildLog "Generating documentation..."
    
    # This would integrate with PlatyPS or similar documentation generation tools
    # For now, we'll just validate that help documentation exists
    
    $moduleFiles = Get-ChildItem -Path "src\MyPowerShellTemplates\Public\*.ps1" -ErrorAction SilentlyContinue
    
    if ($moduleFiles) {
        foreach ($file in $moduleFiles) {
            $content = Get-Content $file -Raw
            if ($content -notmatch '\.SYNOPSIS|\.DESCRIPTION') {
                Write-BuildLog "Missing help documentation in: $($file.Name)" -Level Warning
            }
        }
    }
    
    Write-BuildLog "Documentation check completed" -Level Success
}

function Invoke-BuildRelease {
    Write-BuildLog "Preparing release build..."
    
    # Update version if needed
    $manifestPath = "$OutputPath\MyPowerShellTemplates\MyPowerShellTemplates.psd1"
    if (Test-Path $manifestPath) {
        $manifest = Import-PowerShellDataFile $manifestPath
        Write-BuildLog "Current version: $($manifest.ModuleVersion)"
        
        # In a real scenario, you might bump version here
        # Update-ModuleManifest -Path $manifestPath -ModuleVersion $newVersion
    }
    
    # Create package/archive for distribution
    $archivePath = "MyPowerShellTemplates-$($manifest.ModuleVersion).zip"
    if (Get-Command Compress-Archive -ErrorAction SilentlyContinue) {
        Compress-Archive -Path "$OutputPath\*" -DestinationPath $archivePath -Force
        Write-BuildLog "Created release archive: $archivePath" -Level Success
    }
    
    Write-BuildLog "Release preparation completed" -Level Success
}

#endregion

#region Main Build Logic

try {
    $buildStartTime = Get-Date
    Write-BuildLog "Starting build task: $Task (Configuration: $Configuration)" -Level Info
    
    # Always run prerequisites check
    Test-BuildPrerequisites
    
    switch ($Task) {
        'Clean' {
            Invoke-BuildClean
        }
        'Test' {
            Invoke-BuildTest
        }
        'Analyze' {
            Invoke-BuildAnalysis
        }
        'Documentation' {
            Invoke-BuildDocumentation
        }
        'Build' {
            if ($Force) { Invoke-BuildClean }
            Invoke-BuildCopy
            Invoke-BuildTest
            Invoke-BuildAnalysis
            Invoke-BuildDocumentation
        }
        'Release' {
            Invoke-BuildClean
            Invoke-BuildCopy
            Invoke-BuildTest
            Invoke-BuildAnalysis
            Invoke-BuildDocumentation
            Invoke-BuildRelease
        }
    }
    
    $buildEndTime = Get-Date
    $buildDuration = $buildEndTime - $buildStartTime
    Write-BuildLog "Build completed successfully in $($buildDuration.TotalSeconds.ToString('F1')) seconds" -Level Success
}
catch {
    $buildEndTime = Get-Date
    $buildDuration = $buildEndTime - $buildStartTime
    Write-BuildLog "Build failed after $($buildDuration.TotalSeconds.ToString('F1')) seconds: $($_.Exception.Message)" -Level Error
    exit 1
}

#endregion
