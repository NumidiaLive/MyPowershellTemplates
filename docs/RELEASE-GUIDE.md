# PowerShell Gallery Release Guide

This guide explains how to release MyPowerShellTemplates to the PowerShell Gallery.

## Branch Protection Overview

`main` and `dev` are protected branches. Direct pushes to `main` are blocked — all changes
must arrive via a reviewed PR. This has two important consequences for releasing:

1. `New-Release.ps1` and manual `git push origin main` **cannot be used** as documented
   in older versions of this guide.
2. Tags created by automation (the `github-actions[bot]`) do **not** trigger downstream
   workflows due to a GitHub security restriction. The publish workflow **always** requires
   a manual dispatch after merge.

## Prerequisites

- Repository write access
- PowerShell Gallery API key stored as `PSGALLERY_API_KEY` in repository secrets
- All CI checks passing

### Setting Up the API Key (first-time only)

1. Go to [PowerShell Gallery](https://www.powershellgallery.com/) and sign in
2. Create an API key: glob pattern `MyPowerShellTemplates`, permission `Push new packages and package versions`
3. In the repository: Settings → Secrets and variables → Actions → New repository secret
   - Name: `PSGALLERY_API_KEY`
   - Value: the key from step 2

---

## Release Process (current working flow)

### Step 1 — Bump version on `dev`

Edit `src/MyPowerShellTemplates/MyPowerShellTemplates.psd1` and increment `ModuleVersion`
following [Semantic Versioning](https://semver.org/):

- Bug fixes only → bump **patch** (e.g. `1.5.0` → `1.5.1`)
- New features, backwards-compatible → bump **minor** (e.g. `1.4.1` → `1.5.0`)
- Breaking changes → bump **major** (e.g. `1.x.x` → `2.0.0`)

```bash
# After editing the manifest
git add src/MyPowerShellTemplates/MyPowerShellTemplates.psd1
git commit -m "chore: bump version to 1.5.0"
git push origin dev
```

### Step 2 — Open and merge a PR: `dev` → `main`

```bash
gh pr create --base main --head dev \
  --title "release: vX.Y.Z - short description" \
  --body "Release notes summary"
```

Wait for all CI checks to go green, then merge.

Pushes to `main` and `dev`, and pull requests into either branch, run the full CI
matrix: Windows (PowerShell 5.1 and 7.x), Ubuntu, and macOS, plus the module build
and PSScriptAnalyzer. The security scan runs only for pushes to `main` and for pull
requests whose base is `main`.

### Step 3 — Bot tag is created automatically

After merge, the `Tag Release From Manifest` workflow (`tag-from-manifest.yml`) runs on
`main`, reads the version from the manifest, and pushes a tag `vX.Y.Z`.

> **Note:** This tag is pushed by `github-actions[bot]`. GitHub does not allow bot-pushed
> tags to trigger downstream `on: push: tags:` workflows, so the publish workflow will
> **not** start automatically.

### Step 4 — Manually dispatch the publish workflow (always required)

A tag created by automation does not start the Gallery publish workflow. Dispatch it
manually after confirming:

1. The tag exists on origin (example: `v1.5.0`)
2. CI checks on `main` are green
3. `PSGALLERY_API_KEY` is present in repository secrets

```bash
git fetch --tags
git tag --list "v*" | sort -V | tail -3
gh run list --branch main --limit 5
```

Then dispatch from `main`. The `version` input must exactly match `ModuleVersion`
in `src/MyPowerShellTemplates/MyPowerShellTemplates.psd1`. A tag release is rejected
unless the tagged commit is contained in `main`. A `workflow_dispatch` run is
rejected unless its ref is `refs/heads/main`.

```bash
gh workflow run "Release to PowerShell Gallery" --ref main \
  -f version=1.5.0 \
  -f prerelease=false
```

Monitor the run until `publish` and `github-release` both succeed. The workflow has five
stages; all of them should complete:

```bash
gh run list --workflow=release.yml --limit 5
gh run view <run-id> --log
```

### Step 5 — Verify publication

```bash
# PowerShell Gallery
pwsh -Command "Find-Module MyPowerShellTemplates | Select-Object Name, Version, PublishedDate"

# Install and smoke-test
pwsh -Command "Install-Module MyPowerShellTemplates -Force -Scope CurrentUser; Import-Module MyPowerShellTemplates; Get-Command -Module MyPowerShellTemplates"
```

Also check the GitHub Release was created: https://github.com/NumidiaLive/MyPowershellTemplates/releases

---

## Pre-release Versions

```bash
# version must equal manifest ModuleVersion. prerelease marks the GitHub Release.
gh workflow run "Release to PowerShell Gallery" --ref main \
  -f version=1.5.0 \
  -f prerelease=true
```

---

## Release Pipeline Stages

The `release.yml` workflow runs five sequential jobs:

| Stage | Job | What it does |
|---|---|---|
| 1 | `validate` | Version format, PSScriptAnalyzer, all tests, secret-pattern scan |
| 2 | `build` | Updates manifest version, creates build artifact |
| 3 | `publish` | Publishes to PowerShell Gallery via `Publish-Module` |
| 4 | `github-release` | Creates GitHub Release with release notes and artifact |
| 5 | `notifications` | Prints success summary with package URLs |

---

## Troubleshooting

**Tag exists but publish workflow did not run**
Symptom: a `vX.Y.Z` tag exists, but no new "Release to PowerShell Gallery" run appears.
Expected behaviour — a tag pushed by automation does not fire downstream `on: push: tags:`
workflows. Dispatch the workflow manually (Step 4), confirm the run finished, then verify
the package version on the PowerShell Gallery.

**`Resource not accessible by integration` on merge**
The `github-actions[bot]` token cannot push tags when branch protection requires a human
push. This is handled automatically by `tag-from-manifest.yml` which runs as a workflow
(not a hook) and uses its own `contents: write` permission.

**`Package version already exists` on PSGallery**
PowerShell Gallery does not allow overwriting versions. Bump the version and run from
Step 1 again.

**`The specified API key is invalid`**
- Verify `PSGALLERY_API_KEY` is set in repository secrets
- Check the key has not expired
- Confirm glob pattern matches `MyPowerShellTemplates`

**Tests failing in CI**
Fix tests on `dev` before opening the release PR. Run locally:
```powershell
./build.ps1 -Task Test
Invoke-ScriptAnalyzer -Path ./src -Recurse -Settings PSScriptAnalyzerSettings.psd1
```

---

## Version Strategy

| Change type | Bump | Example |
|---|---|---|
| Bug fixes | Patch | `1.5.0` → `1.5.1` |
| New features | Minor | `1.4.1` → `1.5.0` |
| Breaking changes | Major | `1.5.x` → `2.0.0` |
| Pre-releases | Suffix | `1.5.0-beta1` |

---

## Quick Reference

```bash
# 1. Bump version in psd1, then:
git add src/MyPowerShellTemplates/MyPowerShellTemplates.psd1
git commit -m "chore: bump version to X.Y.Z"
git push origin dev

# 2. PR + merge
gh pr create --base main --head dev --title "release: vX.Y.Z"
# (merge when CI is green)

# 3. Wait ~1 min for bot tag, then dispatch publish from main.
#    version must equal manifest ModuleVersion.
gh workflow run "Release to PowerShell Gallery" --ref main -f version=X.Y.Z -f prerelease=false

# 4. Watch the run
gh run list --workflow=release.yml --limit 3
```
