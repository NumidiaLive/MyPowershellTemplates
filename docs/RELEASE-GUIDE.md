# PowerShell Gallery Release Guide

This is the step-by-step process for releasing MyPowerShellTemplates from `dev`
to `main` and then to the PowerShell Gallery.

Related documents:

- [RELEASE-STATUS.md](RELEASE-STATUS.md) — current version snapshot
- [VERSION-CONTROL-FLOW.md](VERSION-CONTROL-FLOW.md) — branch roles and hotfix flow
- [PUBLIC-READINESS.md](PUBLIC-READINESS.md) — owner-only GitHub settings
- [TESTING-GUIDE.md](TESTING-GUIDE.md) — local Pester and PSScriptAnalyzer usage

## Owner rules

These rules are mandatory:

- `main` is the protected production branch. A merge to `main` is what later
  allows a Gallery release.
- Day-to-day work happens on `dev`. Feature branches open pull requests into
  `dev`.
- `dev` → `main` goes through a reviewed pull request.
- Every merge into `main` **always** uses **Create a merge commit**. Never
  squash and never rebase. v1.5.0 pull request #24 was squash-merged by
  mistake; do not repeat that.
- Only the owner (**NumidiaLive** / Geoffrey) merges to `main` and dispatches
  Gallery releases.
- Do not push directly to `main`. Do not create release tags by hand unless
  `tag-from-manifest.yml` failed and the owner is recovering from that failure.

`Scripts/New-Release.ps1` still contains an older path that commits, tags, and
pushes `main`. Branch protection blocks that path. Use this guide instead.

## Branch protection and required checks

The exact settings currently applied to `main`, `dev`, and `production`, with
commands to check and re-apply them, are in
[BRANCH-PROTECTION.md](BRANCH-PROTECTION.md).

`main` is protected. Direct pushes are blocked. The required status checks,
enforced for everyone, come from `.github/workflows/ci-cd.yml` and must keep
these exact job names:

| Required check | What it does |
| --- | --- |
| `Test on PowerShell 5.1 - windows-latest` | Installs Pester and PSScriptAnalyzer, runs analyzer on `src/`, then runs the full Pester suite on Windows PowerShell 5.1. Fails on analyzer **errors** or any failed test. |
| `Test on PowerShell 7.x - windows-latest` | Same test and analyzer gate on PowerShell 7.x on Windows. |
| `Test on PowerShell 7.x - ubuntu-latest` | Same test and analyzer gate on PowerShell 7.x on Ubuntu. |
| `Test on PowerShell 7.x - macos-latest` | Same test and analyzer gate on PowerShell 7.x on macOS. |
| `Build Module` | Runs after the test matrix. Executes `.\build.ps1 -Task Build -Configuration Release` on Windows and uploads the `build/` artifact. |
| `Security Scan` | Runs only for pushes to `main` and for pull requests whose **base** is `main`. Runs a security-focused PSScriptAnalyzer rule set and a regex secret scan under `src/`. Fails if either finds a hit. |

Do not rename or remove those jobs. GitHub matches required checks by name; a
rename blocks merges to `main`.

Pull requests into `dev` run the four test jobs and `Build Module`. `Security
Scan` is skipped on `dev` pull requests because its `if` condition requires
`main`. That skip is expected.

Additional workflows that are **not** required checks:

- `PSScriptAnalyzer` (`psscriptanalyzer.yml`) writes SARIF. Code scanning
  alerts appear after the repository is public.
- `Scorecard supply-chain security` (`scorecard.yml`) runs on `main` after the
  repository is public and publishes the OpenSSF badge.

## Prerequisites

Complete these once, then reuse them for every release.

### Tools

- Git
- GitHub CLI (`gh`) authenticated as the owner for `main` merges and release
  dispatch:

```bash
gh auth login
gh auth status
gh repo set-default NumidiaLive/MyPowershellTemplates
```

- PowerShell 7.x for local `./build.ps1` (Windows PowerShell 5.1 can run the
  module tests, but the documented local commands use `pwsh` where noted)

### Repository secret `PSGALLERY_API_KEY`

The `publish` job in `release.yml` reads `secrets.PSGALLERY_API_KEY`.

1. Sign in at [PowerShell Gallery](https://www.powershellgallery.com/).
2. Create an API key scoped to glob pattern `MyPowerShellTemplates` with
   permission **Push new packages and package versions**.
3. Store it as a repository secret named `PSGALLERY_API_KEY`:
   **Settings → Secrets and variables → Actions → New repository secret**.

Confirm the name exists (the value is never shown):

```bash
gh secret list
```

### `production` environment reviewer

The `publish` job uses GitHub environment `production`. Configure it so a
Gallery publish waits for the owner:

1. **Settings → Environments → production**
2. Enable **Required reviewers** and add `NumidiaLive`
3. Restrict deployment branches to `main`
4. Leave administrator bypass off if the UI offers that switch

Until that reviewer is configured, a dispatched release can publish without a
manual approval. See [PUBLIC-READINESS.md](PUBLIC-READINESS.md).

## Pre-release checklist

Work on `dev`, or on a feature branch that will merge to `dev`. Do not bump
the version on `main`.

1. Confirm `dev` contains every change that should ship.
2. Bump `ModuleVersion` in
   `src/MyPowerShellTemplates/MyPowerShellTemplates.psd1` using
   [Semantic Versioning](https://semver.org/):
   - patch: bug fixes only (`1.6.0` → `1.6.1`)
   - minor: compatible features (`1.5.0` → `1.6.0`)
   - major: breaking changes (`1.x.x` → `2.0.0`)
3. Write authored `ReleaseNotes` in the same manifest. The release workflow
   keeps those notes; it does not invent them.
4. Add a matching `CHANGELOG.md` section `## [X.Y.Z] - YYYY-MM-DD`.
5. Update user-facing docs (`README.md`, `docs/COMMAND-REFERENCE.md`, and any
   guide whose commands or parameters changed).
6. Run the local build from the repository root:

```powershell
./build.ps1
```

   Record the Pester totals (`Passed`, `Failed`, `Skipped`) and the
   PSScriptAnalyzer error and warning counts. The build fails on any failed
   test or any analyzer **error**. Warnings do not fail the build; review them
   before release.

7. Optionally re-run the same gates separately:

```powershell
./build.ps1 -Task Test
./build.ps1 -Task Analyze
Invoke-ScriptAnalyzer -Path ./src -Recurse -Settings ./PSScriptAnalyzerSettings.psd1
```

8. Open a pull request into `dev` if the version bump is not already on `dev`.
   Wait for CI, then merge that pull request into `dev`.

Example version bump on a working branch:

```bash
git checkout dev
git pull --ff-only origin dev
git checkout -b cursor/release-prep-vX.Y.Z

# edit ModuleVersion, ReleaseNotes, CHANGELOG.md, and docs

pwsh -NoProfile -File ./build.ps1

git add src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 CHANGELOG.md README.md docs
git commit -m "docs: prepare vX.Y.Z release notes and version"
git push -u origin cursor/release-prep-vX.Y.Z

gh pr create --base dev --head cursor/release-prep-vX.Y.Z \
  --title "Release prep: vX.Y.Z" \
  --body "Bump ModuleVersion to X.Y.Z and update release notes."
```

## Release process

Use this sequence after the version bump is on `dev`.

### Step 1 — Open the `dev` → `main` pull request

Only the owner should create and later merge this pull request.

```bash
git fetch origin
git checkout dev
git pull --ff-only origin dev

gh pr create --base main --head dev \
  --title "release: vX.Y.Z" \
  --body "$(cat <<'EOF'
Release MyPowerShellTemplates X.Y.Z from dev to main.

Merge method: Create a merge commit. Do not squash or rebase.

After merge:
1. Wait for tag-from-manifest.yml to create vX.Y.Z
2. Confirm CI on main is green
3. The Gallery release starts automatically after the tag is created
EOF
)"
```

If a release pull request is already open, inspect it instead of opening a
second one:

```bash
gh pr list --base main --head dev
gh pr view <number>
```

### Step 2 — Wait for required checks

```bash
gh pr checks <number>
gh pr view <number> --json statusCheckRollup,mergeable,baseRefName,headRefName
```

All six required checks listed above must pass. On a `dev` → `main` pull
request, `Security Scan` **does** run because the base is `main`.

Also confirm:

```powershell
# Manifest version on the PR head must be the version you intend to ship
git fetch origin
git show origin/dev:src/MyPowerShellTemplates/MyPowerShellTemplates.psd1 |
  Select-String ModuleVersion
```

Do not merge if any required check failed, if `ModuleVersion` is wrong, or if
the changelog and manifest notes disagree.

### Step 3 — Merge with a merge commit

The owner merges. Use a merge commit only:

```bash
gh pr merge <number> --merge
```

Equivalent GitHub UI choice: **Create a merge commit**.

Do **not** use:

```bash
# forbidden for main
gh pr merge <number> --squash
gh pr merge <number> --rebase
```

If the repository still offers squash or rebase in the UI, stop and fix the
repository merge settings first ([PUBLIC-READINESS.md](PUBLIC-READINESS.md)).

After merge:

```bash
git checkout main
git pull --ff-only origin main
git log -1 --oneline
```

The tip of `main` should be a merge commit, not a squash commit.

### Step 4 — Tagging (`tag-from-manifest.yml`)

You do not create the release tag by hand in the normal path.

After a push to `main` that changes
`src/MyPowerShellTemplates/MyPowerShellTemplates.psd1`,
`.github/workflows/tag-from-manifest.yml` runs. It can also be started with
**workflow_dispatch**.

What the workflow does:

1. Checks out `main` with full history.
2. Reads `ModuleVersion` from the manifest.
3. Rejects a version that is not `X.Y.Z` or `X.Y.Z-prerelease`.
4. Builds tag name `v` + that version, for example `v1.6.0`.
5. Asks `git ls-remote --tags origin` whether that tag already exists.
6. If the tag exists, it skips.
7. If the tag does not exist, `github-actions[bot]` creates an annotated tag
   `Release vX.Y.Z` and pushes it to `origin`.

The workflow needs `contents: write` so the bot can push the tag.

Watch it:

```bash
gh run list --workflow=tag-from-manifest.yml --branch main --limit 5
git fetch --tags
git tag --list "v*" | sort -V | tail -5
git rev-parse vX.Y.Z
git rev-parse origin/main
```

The new tag should point at the merge commit on `main`.

**Bot tags do not start the Gallery publish.** `release.yml` listens for
`push` of tags matching `v*.*.*`, but GitHub does not start a second workflow
from a tag pushed with `GITHUB_TOKEN`. A tag created by
`github-actions[bot]` therefore does **not** publish. Always dispatch the
release workflow after the tag exists (Step 5).

A tag pushed by a person would match the `on.push.tags` trigger. The validate
job still requires that tagged commit to be contained in `main`, and the
version must match `ModuleVersion`. The normal path is fully automatic: the
tag job starts the release itself (Step 5).

### Step 5 — Gallery release starts automatically

When the merge to `main` changes `ModuleVersion`, `tag-from-manifest.yml`
creates the `vX.Y.Z` tag and then starts `release.yml` for that version
automatically. You don't need to run anything. Watch it with:

```bash
gh run list --workflow=release.yml --limit 5
```

If the version was already tagged, nothing is started. Use the manual
dispatch below only to re-run a failed release.

#### Manual dispatch (re-run only)

Confirm:

1. `vX.Y.Z` exists on origin
2. Required checks on `main` are green
3. `PSGALLERY_API_KEY` is present
4. `production` environment protection is configured

```bash
gh run list --branch main --limit 8
git fetch --tags
git tag --list "vX.Y.Z"
```

Dispatch from `main`. The `version` input must exactly match manifest
`ModuleVersion`. A `workflow_dispatch` run is rejected unless the ref is
`refs/heads/main`.

```bash
gh workflow run "Release to PowerShell Gallery" --ref main \
  -f version=X.Y.Z \
  -f prerelease=false
```

Find the run and watch it:

```bash
gh run list --workflow=release.yml --limit 5
gh run watch <run-id>
gh run view <run-id> --log
```

`release.yml` jobs, in order:

| Job name | What it does |
| --- | --- |
| `Validate Release Requirements` | Resolves the version, requires `main` for dispatch, checks `ModuleVersion`, runs PSScriptAnalyzer (fails on errors), runs a regex secret scan, then runs the full Pester suite. |
| `Build Release Package` | Copies `src/MyPowerShellTemplates` to the build artifact, imports the module, and uploads the artifact. Authored release notes are left unchanged. |
| `Publish to PowerShell Gallery` | Uses environment `production`, then `Publish-Module` with `PSGALLERY_API_KEY`. |
| `Create GitHub Release` | Builds a zip, takes notes from `CHANGELOG.md` (manifest notes as fallback), and creates the GitHub Release. Needs `contents: write`. |
| `Post-Release Notifications` | Prints success or failure URLs. |

### Step 6 — Approve the `production` environment

When `Publish to PowerShell Gallery` starts, GitHub pauses the job if
`production` has required reviewers.

1. Open the workflow run.
2. Select **Review deployments**.
3. Approve `production`.

CLI:

```bash
gh run view <run-id>
# Open the run URL from that output, then Review deployments → Approve
```

The owner is the reviewer. Do not approve a run whose version, branch, or
checks look wrong.

### Step 7 — Verify the Gallery and the GitHub Release

Wait a few minutes for Gallery indexing, then use a **clean** PowerShell
session:

```powershell
Find-Module -Name MyPowerShellTemplates |
  Select-Object Name, Version, PublishedDate, Description

# Clean session install test
pwsh -NoProfile -Command @"
  Install-Module -Name MyPowerShellTemplates -RequiredVersion X.Y.Z -Scope CurrentUser -Force
  Import-Module MyPowerShellTemplates -Force
  Get-Module MyPowerShellTemplates | Select-Object Name, Version
  Get-Command -Module MyPowerShellTemplates
"@
```

Also verify:

```bash
gh release view vX.Y.Z
gh release view vX.Y.Z --json url,tagName,assets,isPrerelease
```

Gallery page:
https://www.powershellgallery.com/packages/MyPowerShellTemplates/X.Y.Z

GitHub Releases:
https://github.com/NumidiaLive/MyPowershellTemplates/releases

### Step 8 — Sync `main` back into `dev` if needed

A merge commit on `main` can leave `dev` behind. After a successful release,
bring `main` back into `dev` so the next feature branch starts from a shared
history:

```bash
git fetch origin
git checkout dev
git pull --ff-only origin dev
git merge origin/main
git push origin dev
```

If that merge needs a pull request because `dev` is protected:

```bash
gh pr create --base dev --head main \
  --title "chore: sync main back into dev after vX.Y.Z" \
  --body "Back-merge main after the vX.Y.Z release so histories stay aligned."
```

Use a merge commit for that sync as well.

## Pre-release versions

Set `ModuleVersion` to a pre-release string such as `1.6.0-beta1`, merge to
`main` with the same process, then dispatch:

```bash
gh workflow run "Release to PowerShell Gallery" --ref main \
  -f version=1.6.0-beta1 \
  -f prerelease=true
```

`prerelease=true` marks the GitHub Release as a pre-release. The version must
still match the manifest.

## Troubleshooting

**Required check is pending forever after a job rename**
GitHub is waiting for the old required name. Restore the original job `name:`
values in `ci-cd.yml`. Do not rename required jobs.

**`Security Scan` skipped on a pull request into `dev`**
Expected. The job runs for pull requests into `main` and for pushes to `main`.

**Tag exists but `Release to PowerShell Gallery` did not start**
Expected when `github-actions[bot]` pushed the tag. Dispatch Step 5.

**`workflow_dispatch releases must run from refs/heads/main`**
The workflow was started from another branch. Re-run with `--ref main`.

**`Release version 'X.Y.Z' does not match manifest ModuleVersion`**
The dispatch input, the tag, and `ModuleVersion` on `main` must be identical.
Fix `dev`, release again, or dispatch the version that is actually on `main`.

**`Tag 'vX.Y.Z' is not contained in main`**
A tag was pushed for a commit that is not on `main`. Do not publish it.
Move the version onto `main` through the normal pull request, then dispatch.

**`production` job waits with no reviewer prompt**
Environment protection is missing. Configure required reviewers before the
next release. If a run is already waiting, approve it only after checking the
version.

**`PSGALLERY_API_KEY secret is not set`**
Create the repository secret. Confirm with `gh secret list`.

**`The specified API key is invalid`**
The key expired, was revoked, or the glob pattern does not include
`MyPowerShellTemplates`. Create a new key and update the secret.

**`Package version already exists`**
The Gallery does not allow overwrite or reuse of a version number. Unlist the
bad package if needed, bump to a new version, and release that new version.

**Tests or analyzer fail on the `dev` → `main` pull request**
Fix on `dev` first. Do not merge a red release pull request.

**`tag-from-manifest.yml` failed with a permissions error**
The workflow needs `contents: write`. After a permissions fix, dispatch
**Tag Release From Manifest** from `main`, or have the owner create the
annotated tag on the `main` merge commit and push that tag.

**Need to re-run a failed publish after a transient Gallery error**
If the Gallery did **not** accept the package, re-dispatch the same version
from `main`. If the Gallery **did** accept it, do not reuse that version.

## Rollback

PowerShell Gallery versions cannot be deleted and cannot be reused.

1. Unlist the bad version so it is hidden from default search and install:
   - Open https://www.powershellgallery.com/packages/MyPowerShellTemplates
   - Sign in as the package owner
   - Open the bad version → **Manage package** / listing options → **Unlist**
2. Leave the GitHub Release in place or mark it clearly; do not retag the
   same version onto a different commit.
3. Ship a fixed **new** patch version through the normal `dev` → `main` →
   dispatch flow.

Users who already installed the bad version should install the new patch:

```powershell
Update-Module -Name MyPowerShellTemplates
# or
Install-Module -Name MyPowerShellTemplates -RequiredVersion X.Y.Z -Force
```

There is no supported "republish 1.6.0" path after 1.6.0 has been accepted by
the Gallery.

## Hotfix flow

Use this when `main` / the Gallery release is broken and `dev` may already
contain unreleased work.

1. Branch from `main`:

```bash
git fetch origin
git checkout main
git pull --ff-only origin main
git checkout -b hotfix/short-topic
```

2. Fix the bug, bump the **patch** version, and update `ReleaseNotes` plus
   `CHANGELOG.md`.
3. Run `./build.ps1`.
4. Open a pull request. Prefer landing the fix on `dev` first when `dev` can
   take it. If `main` must be repaired immediately, the owner opens a reviewed
   pull request into `main` and merges with `gh pr merge --merge`.
5. Wait for the tag, dispatch the Gallery workflow from `main`, approve
   `production`, and verify.
6. Merge or cherry-pick the hotfix back into `dev` so the next release does
   not regress.

```bash
# After the hotfix is on main
git checkout dev
git pull --ff-only origin dev
git merge origin/main
git push origin dev
```

Never squash a hotfix into `main`.

## Version strategy

| Change type | Bump | Example |
| --- | --- | --- |
| Bug fixes | Patch | `1.6.0` → `1.6.1` |
| New features | Minor | `1.5.0` → `1.6.0` |
| Breaking changes | Major | `1.6.x` → `2.0.0` |
| Pre-releases | Suffix | `1.6.0-beta1` |

## Quick reference

```bash
# 0. Local gate on the release commit
pwsh -NoProfile -File ./build.ps1

# 1. Version bump lands on dev through a PR (feature branch -> dev)

# 2. Owner opens the release PR
gh pr create --base main --head dev --title "release: vX.Y.Z"

# 3. Required checks must pass, then merge with a merge commit
gh pr checks <number>
gh pr merge <number> --merge

# 4. Wait for the bot tag
gh run list --workflow=tag-from-manifest.yml --branch main --limit 3
git fetch --tags
git tag --list "vX.Y.Z"

# 5. The tag job starts the Gallery release automatically (manual re-run only if it failed:
#    gh workflow run "Release to PowerShell Gallery" --ref main -f version=X.Y.Z -f prerelease=false)

# 6. Approve the production environment, then verify
gh run list --workflow=release.yml --limit 3
gh release view vX.Y.Z
```

```powershell
Find-Module -Name MyPowerShellTemplates | Select-Object Name, Version, PublishedDate
Install-Module -Name MyPowerShellTemplates -RequiredVersion X.Y.Z -Scope CurrentUser
```
