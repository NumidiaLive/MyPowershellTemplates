# 🚀 PowerShell Gallery Release Guide

This guide explains how to release MyPowerShellTemplates to the PowerShell Gallery using our automated CI/CD pipeline.

## 📋 Prerequisites

Before creating a release, ensure you have:

1. **PowerShell Gallery API Key**: Required for publishing
2. **Repository Write Access**: To push tags and create releases
3. **All Tests Passing**: CI/CD pipeline must be green
4. **Clean Working Directory**: No uncommitted changes

## 🔧 Setup Requirements

### 1. PowerShell Gallery API Key

To publish to PowerShell Gallery, you need an API key:

1. **Create PowerShell Gallery Account**
   - Visit [PowerShell Gallery](https://www.powershellgallery.com/)
   - Sign in with Microsoft account
   - Go to "Manage My Packages"

2. **Generate API Key**
   - Click "Create New API Key"
   - Name: `MyPowerShellTemplates-CI`
   - Glob Pattern: `MyPowerShellTemplates`
   - Select permissions: `Push new packages and package versions`
   - Copy the generated key

3. **Add to GitHub Secrets**
   - Go to repository Settings → Secrets and variables → Actions
   - Click "New repository secret"
   - Name: `PSGALLERY_API_KEY`
   - Value: Your API key from step 2
   - Click "Add secret"

### 2. Environment Protection (Optional)

For additional security, set up environment protection:

1. Go to Settings → Environments
2. Create environment named `production`
3. Add protection rules:
   - Required reviewers
   - Wait timer
   - Deployment branches

## 🚀 Release Process

### Option 1: Automated Release (Recommended)

Use the provided release script for a fully automated process:

```powershell
# Navigate to repository root
cd /path/to/MyPowershellTemplates

# Patch version bump (1.0.0 → 1.0.1)
.\Scripts\New-Release.ps1 -BumpType Patch

# Minor version bump (1.0.0 → 1.1.0)
.\Scripts\New-Release.ps1 -BumpType Minor  

# Major version bump (1.0.0 → 2.0.0)
.\Scripts\New-Release.ps1 -BumpType Major

# Specific version
.\Scripts\New-Release.ps1 -Version "1.5.0"

# Pre-release
.\Scripts\New-Release.ps1 -Version "2.0.0-beta1"
```

The script will:
1. ✅ Update module version
2. ✅ Run all tests and validations
3. ✅ Update module manifest
4. ✅ Create and push git tag
5. ✅ Trigger automated release pipeline

### Automated Tag Stopgap (When Publish Does Not Start)

If the version tag is created by automation but the publish workflow does not start, run the release workflow manually as a stopgap.

Use this after confirming:
1. The tag exists on origin (example: `v1.4.1`)
2. CI checks on `main` are green
3. `PSGALLERY_API_KEY` is present in repository secrets

Run from repository root:

```bash
gh workflow run "Release to PowerShell Gallery" \
   -f version=1.4.1 \
   -f prerelease=false
```

Then monitor the run in GitHub Actions until `publish` and `github-release` both succeed.

### Option 2: Manual Tag Release

If you prefer manual control:

```bash
# Update version in manifest manually
# Commit changes
git add src/MyPowerShellTemplates/MyPowerShellTemplates.psd1
git commit -m "chore: bump version to 1.2.3"

# Create and push tag
git tag v1.2.3
git push origin main
git push origin v1.2.3
```

### Option 3: GitHub Web Interface

1. Go to repository → Releases
2. Click "Create a new release"
3. Choose "Create new tag" 
4. Tag: `v1.2.3` (must start with 'v')
5. Target: `main` branch
6. Release title: `MyPowerShellTemplates 1.2.3`
7. Auto-generate release notes or write custom
8. Click "Publish release"

## 📊 Release Pipeline Stages

The automated pipeline consists of several stages:

### 1. **Validation Stage**
- ✅ Version format validation
- ✅ PSScriptAnalyzer compliance
- ✅ All tests must pass
- ✅ Cross-platform compatibility

### 2. **Build Stage**  
- 📦 Update module version
- 📦 Create build artifacts
- 📦 Test module import
- 📦 Generate release package

### 3. **Publish Stage**
- 🚀 Publish to PowerShell Gallery
- 🚀 Verify publication success
- 🚀 Update package metadata

### 4. **GitHub Release Stage**
- 📋 Create GitHub release
- 📋 Upload release artifacts  
- 📋 Generate release notes
- 📋 Tag repository

### 5. **Notification Stage**
- 📧 Success/failure notifications
- 📧 Package URLs and instructions

## 🔍 Monitoring Releases

### GitHub Actions
Monitor pipeline progress:
- Go to Actions tab in repository
- Look for "Release to PowerShell Gallery" workflow
- Check each stage for success/failure

### PowerShell Gallery
Verify publication:
- Visit: `https://www.powershellgallery.com/packages/MyPowerShellTemplates`
- Check version number and publish date
- Test installation: `Install-Module MyPowerShellTemplates`

### GitHub Releases
Confirm release creation:
- Go to repository → Releases
- Verify release notes and artifacts
- Check download links

## 🐛 Troubleshooting

### Common Issues

**❌ API Key Invalid**
```
Error: Failed to publish to PowerShell Gallery: The specified API key is invalid
```
- Verify `PSGALLERY_API_KEY` secret is set correctly
- Check API key hasn't expired
- Ensure key has correct permissions

**❌ Version Already Exists**
```
Error: Package version already exists
```
- PowerShell Gallery doesn't allow overwriting versions
- Increment version number and retry
- Use `-BumpType Patch` to auto-increment

**❌ Tests Failing**
```
Error: Tests failed: 2 failed out of 26 total tests
```
- Fix failing tests before release
- Run locally: `Invoke-Pester ./tests`
- Check PSScriptAnalyzer: `Invoke-ScriptAnalyzer ./src`

**❌ Invalid Version Format**
```
Error: Invalid version format
```
- Use semantic versioning: `X.Y.Z`
- Pre-releases: `X.Y.Z-alpha`, `X.Y.Z-beta1`
- Tags must start with 'v': `v1.2.3`

**❌ Missing Permissions**
```
Error: Resource not accessible by integration
```
- Check GitHub token permissions
- Verify environment protection settings
- Ensure GITHUB_TOKEN has required scopes

**❌ Tag exists but PowerShell Gallery publish did not run**
```
Symptom: vX.Y.Z tag exists, but no new "Release to PowerShell Gallery" run appears
```
- This can happen when a tag is pushed by automation and downstream workflow triggers are not fired.
- Use the manual stopgap workflow dispatch documented above.
- Confirm release completion in Actions and then verify package version on PowerShell Gallery.

### Debug Steps

1. **Check Workflow Logs**
   ```
   Actions → Release to PowerShell Gallery → View logs
   ```

2. **Validate Locally**
   ```powershell
   # Run same validations as pipeline
   .\Scripts\New-Release.ps1 -WhatIf -Version "1.0.0"
   ```

3. **Test Module Import**
   ```powershell
   Import-Module ./src/MyPowerShellTemplates -Force
   Get-Module MyPowerShellTemplates
   ```

4. **Manual Validation**
   ```powershell
   # PSScriptAnalyzer
   Invoke-ScriptAnalyzer -Path ./src -Recurse
   
   # Pester Tests
   Invoke-Pester ./tests
   ```

## 📚 Version Strategy

We follow [Semantic Versioning](https://semver.org/):

- **MAJOR** version: Breaking changes
- **MINOR** version: New features (backwards compatible)
- **PATCH** version: Bug fixes (backwards compatible)

### Examples:
- `1.0.0` → `1.0.1` (patch: bug fix)
- `1.0.0` → `1.1.0` (minor: new feature)  
- `1.0.0` → `2.0.0` (major: breaking change)
- `1.0.0-beta1` (pre-release)

## 🎯 Best Practices

1. **Test Thoroughly**: Always run full test suite before release
2. **Update Documentation**: Keep README and help files current
3. **Semantic Versioning**: Follow semver guidelines strictly
4. **Release Notes**: Write clear, helpful release notes
5. **Monitor Pipeline**: Watch for failures and act quickly
6. **Test Installation**: Verify `Install-Module` works after release
7. **Environment Protection**: Use GitHub environments for production
8. **API Key Security**: Rotate keys regularly, use minimal permissions

## 📞 Support

If you encounter issues with releases:

1. Check this documentation first
2. Review GitHub Actions workflow logs  
3. Test locally with provided scripts
4. Check PowerShell Gallery package status
5. Create GitHub issue with full error details

---

## 🏁 Quick Start Checklist

- [ ] PowerShell Gallery account created
- [ ] API key generated and added to GitHub secrets
- [ ] All tests passing locally
- [ ] Working directory clean
- [ ] Ready to release!

**Simple release command:**
```powershell
.\Scripts\New-Release.ps1 -BumpType Patch
```

That's it! The automation handles the rest. 🚀