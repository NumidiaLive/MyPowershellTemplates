<#
.SYNOPSIS
    Prepares a new release of MyPowerShellTemplates module.

.DESCRIPTION
    This script automates the release preparation process by:
    - Updating module version numbers
    - Running comprehensive tests
    - Validating PSScriptAnalyzer compliance
    - Generating changelog entries
    - Creating and pushing git tags
    - Triggering the automated release pipeline

.PARAMETER BumpType
    The type of version bump to perform: Major, Minor, or Patch.

.PARAMETER Version
    Specific version to set (overrides BumpType).

.PARAMETER SkipTests
    Skip running tests (not recommended for production releases).

.PARAMETER SkipTag
    Skip creating and pushing git tag (for testing purposes).

.PARAMETER WhatIf
    Show what would be done without making changes.

.EXAMPLE
    .\New-Release.ps1 -BumpType Patch
    Increments the patch version (e.g., 1.0.0 -> 1.0.1)

.EXAMPLE
    .\New-Release.ps1 -Version "2.1.0"
    Sets the version to 2.1.0

.EXAMPLE
    .\New-Release.ps1 -Version "1.6.0-beta1"
    Creates a pre-release version

.NOTES
    Version:        1.0.0
    Author:         NumidiaLive
    Creation Date:  2024-09-14
    Purpose:        Historical release helper. Do not use this script to publish.
                    main is protected. Follow docs/RELEASE-GUIDE.md: bump the
                    version on dev, merge to main with a merge commit, wait for
                    tag-from-manifest.yml, then dispatch the Gallery workflow.

.LINK
    https://github.com/NumidiaLive/MyPowershellTemplates
#>
[CmdletBinding(SupportsShouldProcess, DefaultParameterSetName = 'Bump')]
param(
    [Parameter(Mandatory = $true, ParameterSetName = 'Bump')]
    [ValidateSet('Major', 'Minor', 'Patch')]
    [string]$BumpType,

    [Parameter(Mandatory = $true, ParameterSetName = 'Specific')]
    [ValidateScript({
        if ($_ -notmatch '^\d+\.\d+\.\d+(-[\w\d.-]+)?$') {
            throw "Version must be in format X.Y.Z or X.Y.Z-prerelease"
        }
        $true
    })]
    [string]$Version,

    [Parameter()]
    [switch]$SkipTests,

    [Parameter()]
    [switch]$SkipTag
)

begin {
    Write-Host "*** MyPowerShellTemplates Release Preparation ***" -ForegroundColor Cyan
    Write-Host "===============================================" -ForegroundColor Cyan
    
    $ErrorActionPreference = 'Stop'
    
    # Define paths
    $rootPath = Split-Path -Parent $PSScriptRoot
    $manifestPath = Join-Path $rootPath "src\MyPowerShellTemplates\MyPowerShellTemplates.psd1"
    $testPath = Join-Path $rootPath "tests"
    $srcPath = Join-Path $rootPath "src"
    
    # Verify we're in a git repository
    try {
        $null = git rev-parse --git-dir 2>$null
    } catch {
        throw "This script must be run from within a git repository"
    }
    
    # Check for uncommitted changes
    $gitStatus = git status --porcelain
    if ($gitStatus -and -not $WhatIf) {
        Write-Warning "There are uncommitted changes in the repository:"
        $gitStatus | ForEach-Object { Write-Host "  $_" -ForegroundColor Yellow }
        $continue = Read-Host "Continue anyway? (y/N)"
        if ($continue -ne 'y' -and $continue -ne 'Y') {
            throw "Release cancelled due to uncommitted changes"
        }
    }
}

process {
    try {
        # Step 1: Determine new version
        Write-Host "`n[Step 1] Determining version..." -ForegroundColor Green
        
        if (-not (Test-Path $manifestPath)) {
            throw "Module manifest not found: $manifestPath"
        }
        
        $manifest = Import-PowerShellDataFile -Path $manifestPath
        $currentVersion = [version]$manifest.ModuleVersion
        
        Write-Host "  Current version: $currentVersion" -ForegroundColor White
        
        if ($PSCmdlet.ParameterSetName -eq 'Bump') {
            switch ($BumpType) {
                'Major' { $newVersion = [version]::new($currentVersion.Major + 1, 0, 0) }
                'Minor' { $newVersion = [version]::new($currentVersion.Major, $currentVersion.Minor + 1, 0) }
                'Patch' { $newVersion = [version]::new($currentVersion.Major, $currentVersion.Minor, $currentVersion.Build + 1) }
            }
            $newVersionString = $newVersion.ToString()
        } else {
            $newVersionString = $Version
            if ($Version -match '^(\d+)\.(\d+)\.(\d+)') {
                $newVersion = [version]::new([int]$Matches[1], [int]$Matches[2], [int]$Matches[3])
            }
        }
        
        Write-Host "  New version: $newVersionString" -ForegroundColor Green
        
        # Step 2: Run tests and validation
        if (-not $SkipTests) {
            Write-Host "`n[Step 2] Running tests and validation..." -ForegroundColor Green
            
            # Install required modules
            Write-Host "  Installing/updating test dependencies..." -ForegroundColor White
            Set-PSRepository -Name PSGallery -InstallationPolicy Trusted -WarningAction SilentlyContinue
            Install-Module -Name Pester -Force -Scope CurrentUser -SkipPublisherCheck -WarningAction SilentlyContinue
            Install-Module -Name PSScriptAnalyzer -Force -Scope CurrentUser -WarningAction SilentlyContinue
            
            # Run PSScriptAnalyzer
            Write-Host "  Running PSScriptAnalyzer..." -ForegroundColor White
            $analysisResults = Invoke-ScriptAnalyzer -Path $srcPath -Recurse -Settings (Join-Path $rootPath "PSScriptAnalyzerSettings.psd1")
            
            if ($analysisResults) {
                Write-Host "  [ERROR] PSScriptAnalyzer found issues:" -ForegroundColor Red
                $analysisResults | Format-Table -AutoSize
                throw "PSScriptAnalyzer validation failed. Please fix issues before release."
            } else {
                Write-Host "  [SUCCESS] PSScriptAnalyzer: No issues found" -ForegroundColor Green
            }
            
            # Run Pester tests
            Write-Host "  Running Pester tests..." -ForegroundColor White
            $pesterConfig = New-PesterConfiguration
            $pesterConfig.Run.Path = $testPath
            $pesterConfig.Run.PassThru = $true
            $pesterConfig.Output.Verbosity = 'Normal'
            
            $testResults = Invoke-Pester -Configuration $pesterConfig
            
            if ($testResults.FailedCount -gt 0) {
                Write-Host "  [ERROR] Tests failed: $($testResults.FailedCount)/$($testResults.TotalCount)" -ForegroundColor Red
                throw "Tests failed. Please fix failing tests before release."
            } else {
                Write-Host "  [SUCCESS] All tests passed: $($testResults.PassedCount)/$($testResults.TotalCount)" -ForegroundColor Green
            }
        } else {
            Write-Host "`n[WARNING] Step 2: Skipping tests (not recommended)" -ForegroundColor Yellow
        }
        
        # Step 3: Update module manifest
        Write-Host "`n[Step 3] Updating module manifest..." -ForegroundColor Green
        
        if ($PSCmdlet.ShouldProcess($manifestPath, "Update module version to $newVersionString")) {
            $manifestContent = Get-Content -Path $manifestPath -Raw
            $manifestContent = $manifestContent -replace "ModuleVersion\s*=\s*'[^']*'", "ModuleVersion     = '$newVersionString'"
            
            # Update release notes with current date
            $releaseDate = (Get-Date).ToString('yyyy-MM-dd')
            $versionHeader = "## v$newVersionString ($releaseDate)"
            
            if ($manifestContent -match "ReleaseNotes = @'([^@]*)'@") {
                $currentNotes = $Matches[1].Trim()
                $newNotes = "$versionHeader`n- Version bump via release script`n`n$currentNotes"
                $manifestContent = $manifestContent -replace "(ReleaseNotes = @')([^@]*)'@", "`$1`n$newNotes`n'@"
            }
            
            Set-Content -Path $manifestPath -Value $manifestContent -Encoding UTF8
            Write-Host "  [SUCCESS] Module manifest updated" -ForegroundColor Green
        }
        
        # Step 4: Test module import
        Write-Host "`n[Step 4] Testing module import..." -ForegroundColor Green
        
        if ($PSCmdlet.ShouldProcess($manifestPath, "Test module import")) {
            try {
                Import-Module $manifestPath -Force
                $module = Get-Module -Name MyPowerShellTemplates
                
                if ($module.Version -eq $newVersionString -or $module.Version.ToString() -eq $newVersionString) {
                    Write-Host "  [SUCCESS] Module imports successfully with version $($module.Version)" -ForegroundColor Green
                    Write-Host "  [INFO] Exported functions: $($module.ExportedFunctions.Count)" -ForegroundColor White
                } else {
                    throw "Version mismatch: Expected $newVersionString, got $($module.Version)"
                }
            } catch {
                throw "Failed to import updated module: $_"
            }
        } else {
            Write-Host "  [INFO] Skipping module import test in WhatIf mode" -ForegroundColor Yellow
        }
        
        # Step 5: Create git tag
        if (-not $SkipTag) {
            Write-Host "`n[Step 5] Creating git tag..." -ForegroundColor Green
            
            $tagName = "v$newVersionString"
            $tagMessage = "Release $newVersionString"
            
            if ($PSCmdlet.ShouldProcess("git repository", "Create tag $tagName")) {
                # Commit the manifest changes
                git add $manifestPath
                git commit -m "chore: bump version to $newVersionString"
                
                # Create and push tag
                git tag -a $tagName -m $tagMessage
                
                Write-Host "  [SUCCESS] Created tag: $tagName" -ForegroundColor Green
                Write-Host "  [INFO] Pushing changes and tag to origin..." -ForegroundColor White
                
                git push origin main
                git push origin $tagName
                
                Write-Host "  [SUCCESS] Changes and tag pushed successfully" -ForegroundColor Green
            } else {
                Write-Host "  [INFO] Would create tag: $tagName (WhatIf mode)" -ForegroundColor Yellow
            }
        } else {
            Write-Host "`n[WARNING] Step 5: Skipping git tag creation" -ForegroundColor Yellow
        }
        
        # Step 6: Summary
        Write-Host "`n*** Release preparation completed! ***" -ForegroundColor Green
        Write-Host "====================================" -ForegroundColor Green
        Write-Host "  Version: $newVersionString" -ForegroundColor White
        Write-Host "  Tag: v$newVersionString" -ForegroundColor White
        
        if (-not $SkipTag -and -not $WhatIf) {
            Write-Host "  [INFO] GitHub Actions release workflow should now be triggered automatically" -ForegroundColor Cyan
            Write-Host "  [INFO] Monitor progress at: https://github.com/NumidiaLive/MyPowershellTemplates/actions" -ForegroundColor Cyan
        } else {
            Write-Host "  [WARNING] Remember to push the tag to trigger the automated release" -ForegroundColor Yellow
        }
        
        Write-Host "`n[Next Steps]:" -ForegroundColor White
        Write-Host "  1. Monitor GitHub Actions workflow" -ForegroundColor Gray
        Write-Host "  2. Verify PowerShell Gallery publication" -ForegroundColor Gray
        Write-Host "  3. Check GitHub Release creation" -ForegroundColor Gray
        Write-Host "  4. Test installation: Install-Module MyPowerShellTemplates" -ForegroundColor Gray
        
    } catch {
        Write-Host "`n[ERROR] Release preparation failed!" -ForegroundColor Red
        Write-Host "Error: $_" -ForegroundColor Red
        throw
    }
}

end {
    Write-Host "`n*** Release script completed. ***" -ForegroundColor Cyan
}