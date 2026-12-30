# Release status

Related documents:

- [RELEASE-GUIDE.md](RELEASE-GUIDE.md) — full `dev` → `main` → Gallery procedure
- [VERSION-CONTROL-FLOW.md](VERSION-CONTROL-FLOW.md) — branch roles
- [PUBLIC-READINESS.md](PUBLIC-READINESS.md) — owner-only settings before going public

## Current snapshot

- Published version: **1.5.0** (tag `v1.5.0`, PowerShell Gallery)
- Next version after the 1.6.0 prep lands on `dev`: **1.6.0**
- `dev` contains PRs #27, #28, and #29 since the v1.5.0 tag:
  - Interactive TUI examples in `Examples/InteractiveTui/`
  - Public `Show-PstTuiShowcase` and `New-PstTuiScript`
  - `New-PstFunction -Template Tui|InteractiveTui -PSVersion`
  - Flicker-free TUI rendering, Terminal theme default, UTF-8/ASCII fallback, and exit cleanup
- v1.5.0 pull request #24 was squash-merged to `main` by mistake. Future
  `dev` → `main` merges must use **Create a merge commit**.

## What the 1.6.0 prep does

- Bumps `ModuleVersion` to `1.6.0`
- Adds release notes and changelog entries
- Documents every public command and parameter

The public-readiness work (release guide, security workflows, badges, and
owner settings checklist) is stacked on that prep and should merge to `dev`
after the 1.6.0 prep pull request.

## What this prep does not do

- Merge to `main`
- Create a git tag
- Publish to the PowerShell Gallery
- Change repository visibility
- Change branch protection or other repository settings

## Release after the 1.6.0 prep is merged to `dev`

Only the owner merges to `main` and dispatches the Gallery release.

1. Open a pull request from `dev` into `main`.
2. Wait for the six required checks, including `Security Scan` (it runs
   because the base is `main`).
3. Merge with a merge commit: `gh pr merge <number> --merge`.
4. Wait for `tag-from-manifest.yml` to create `v1.6.0`. A bot-pushed tag does
   **not** start the Gallery workflow.
5. Dispatch from `main`:

```bash
gh workflow run "Release to PowerShell Gallery" --ref main -f version=1.6.0
```

6. Approve the `production` environment, then verify with `Find-Module` and a
   clean-session `Install-Module`.

See [RELEASE-GUIDE.md](RELEASE-GUIDE.md) for the full protected-branch flow,
rollback, and hotfix steps.
