# Version Control Flow

#git #workflow #branching #release

## Purpose

This guide defines the branch strategy for fixes and features so changes are validated consistently and merged safely.

Related documents:

- [RELEASE-GUIDE.md](RELEASE-GUIDE.md) — `dev` → `main` → PowerShell Gallery
- [RELEASE-STATUS.md](RELEASE-STATUS.md) — current version snapshot
- [PUBLIC-READINESS.md](PUBLIC-READINESS.md) — owner-only protection settings

## Branch Roles

- `main`: Protected production branch. A merge to `main` is what later allows a Gallery release.
- `dev`: Integration branch for completed feature and fix work.
- `issue/*`, `feature/*`, `fix/*`, `hotfix/*`, `cursor/*`: Short-lived working branches.

## Owner rules

- Work happens on `dev`. Feature branches open pull requests into `dev`.
- `dev` → `main` goes through a reviewed pull request.
- Every merge into `main` uses **Create a merge commit**. Never squash or rebase.
  v1.5.0 pull request #24 was squash-merged by mistake.
- Only the owner (`NumidiaLive` / Geoffrey) merges to `main` and dispatches releases.

## Branch Protection Requirements

`dev` and `main` are protected.

Minimum settings:

- Disable branch deletion
- Disable force pushes
- Require a pull request for changes
- Require status checks before merge
- On `main`, require the six `ci-cd.yml` checks listed in [RELEASE-GUIDE.md](RELEASE-GUIDE.md)
- Do not require linear history; `main` uses merge commits

Current status:

- `dev` has branch protection enabled
- `main` has branch protection enabled
- Confirm required check names and merge-commit-only settings in [PUBLIC-READINESS.md](PUBLIC-READINESS.md)

## Daily Development Flow

1. Sync from origin:

```bash
git checkout dev
git pull --ff-only origin dev
```

2. Create a work branch from `dev`:

```bash
git checkout -b issue/<short-topic>
```

3. Implement changes and run local validation:

```powershell
./build.ps1
```

4. Push branch and open PR to `dev`:

```bash
git push -u origin issue/<short-topic>
gh pr create --base dev --head issue/<short-topic>
```

5. Wait for CI to pass (Windows/Linux/macOS) and review approval.

6. Merge PR into `dev`.

7. Delete merged work branch locally and remotely:

```bash
git checkout dev
git branch -d issue/<short-topic>
git push origin --delete issue/<short-topic>
```

## Promotion Flow

1. Stabilize in `dev`.
2. Open PR: `dev` -> `main`.
3. Wait for the required checks, including `Security Scan`.
4. The owner merges into `main` with a merge commit:

```bash
gh pr merge <number> --merge
```

5. Follow [RELEASE-GUIDE.md](RELEASE-GUIDE.md) to tag, dispatch, approve `production`, and verify the Gallery.

## Hotfix Flow

1. Branch from `main`:

```bash
git checkout main
git pull --ff-only origin main
git checkout -b hotfix/<short-topic>
```

2. Land the fix on `dev` when that is safe. If `main` must be repaired immediately, the owner opens a reviewed pull request into `main`.
3. Merge to `main` with a merge commit only.
4. Back-merge `main` into `dev` so histories stay aligned.

See the hotfix and rollback sections in [RELEASE-GUIDE.md](RELEASE-GUIDE.md).

## Guardrails for Linux/Cross-Platform Work

- Always compose paths with `Join-Path` in scripts/tests.
- Keep test file operations inside `$TestDrive`.
- Avoid hardcoded Windows paths in docs/examples.
- Use relative paths (`./src`, `./tests`) in commands.

## Quick Checklist Before PR

- Tests pass locally.
- PSScriptAnalyzer has no new errors.
- CI passes on all matrix jobs.
- Target branch is correct (`dev` for feature/fix, `main` for release/hotfix).
- Work branch is deleted after merge.
