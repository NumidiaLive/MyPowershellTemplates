# Release status

## Current snapshot

- Published version: **1.5.0** (tag `v1.5.0`, PowerShell Gallery)
- Next version on `dev` after this prep: **1.6.0**
- `dev` contains PRs #27, #28, and #29 since the v1.5.0 tag:
  - Interactive TUI examples in `Examples/InteractiveTui/`
  - Public `Show-PstTuiShowcase` and `New-PstTuiScript`
  - `New-PstFunction -Template Tui|InteractiveTui -PSVersion`
  - Flicker-free TUI rendering, Terminal theme default, UTF-8/ASCII fallback, and exit cleanup

## What this 1.6.0 prep does

- Bumps `ModuleVersion` to `1.6.0`
- Adds release notes and changelog entries
- Documents every public command and parameter

## What this prep does not do

- Merge to `main`
- Create a git tag
- Publish to the PowerShell Gallery
- Change repository visibility

## Release after this PR is merged to `dev`

1. Open a merge-commit PR from `dev` into `main`.
2. Wait for CI, then merge.
3. Confirm the `v1.6.0` tag exists.
4. Dispatch the Gallery workflow from `main`:

```bash
gh workflow run "Release to PowerShell Gallery" -f version=1.6.0
```

See [RELEASE-GUIDE.md](RELEASE-GUIDE.md) for the full protected-branch flow.
