# Release status

Related documents:

- [RELEASE-GUIDE.md](RELEASE-GUIDE.md) — full `dev` → `main` → Gallery procedure
- [VERSION-CONTROL-FLOW.md](VERSION-CONTROL-FLOW.md) — branch roles
- [PUBLIC-READINESS.md](PUBLIC-READINESS.md) — owner-only settings before going public
- [MIGRATION-2.0.md](MIGRATION-2.0.md) — breaking changes in 2.0.0

## Current snapshot

- Published module version on `main`: **1.6.0**
- Next version: **2.0.0**.
- `dev` contains the fullscreen TUI speed-up, inline mode and the 16-demo gallery, the display-mode UI API, quiet import, and non-interactive detection from pull request #44.
- This prep branch adds the 2.0.0 version bump, removes `Open-PstGuiFunctionSelector`, and records the complexity-level review.

## What the 2.0.0 prep does

- Bumps `ModuleVersion` to `2.0.0`
- Removes the `Open-PstGuiFunctionSelector` alias
- Adds release notes, changelog, migration notes, and the 2.x compatibility pin
- Updates the public-readiness checklist for the go-public sequence

## What this prep does not do

- Merge to `main`
- Create a git tag
- Publish to the PowerShell Gallery
- Change repository visibility
- Change branch protection, environments, or runner registration

## Release after the 2.0.0 prep is merged to `dev`

Only the owner merges to `main` and dispatches the Gallery release. Complete the go-public checklist in [PUBLIC-READINESS.md](PUBLIC-READINESS.md) first.

1. Open a pull request from `dev` into `main`.
2. Wait for the six required checks, including `Security Scan` (it runs because the base is `main`).
3. Merge with a merge commit.
4. `tag-from-manifest.yml` creates `v2.0.0` and then starts the Gallery release.
5. Approve the `production` environment, then verify with `Find-Module` and a clean-session `Install-Module`.

See [RELEASE-GUIDE.md](RELEASE-GUIDE.md) for the full protected-branch flow, rollback, and hotfix steps.
