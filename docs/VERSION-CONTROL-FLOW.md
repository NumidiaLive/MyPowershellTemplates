# Version Control Flow

#git #workflow #branching #release

## Purpose

This guide defines the branch strategy for fixes and features so changes are validated consistently and merged safely.

## Branch Roles

- `main`: Production-ready history only
- `dev`: Integration branch for completed feature/fix work
- `issue/*`, `feature/*`, `fix/*`, `hotfix/*`: Short-lived working branches

## Branch Protection Requirements

`dev` and `main` should be protected.

Minimum settings:
- Disable branch deletion (`allow_deletions: false`)
- Disable force pushes
- Require pull request for changes
- Require status checks before merge

Current status:
- `dev` has branch protection enabled
- `dev` deletion is blocked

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
./build.ps1 -Task Test -TestOutputVerbosity Normal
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
3. Run full CI and release checks.
4. Merge into `main`.

## Hotfix Flow

1. Branch from `main`:

```bash
git checkout main
git pull --ff-only origin main
git checkout -b hotfix/<short-topic>
```

2. PR hotfix into `main`.
3. Back-merge to `dev` so histories stay aligned.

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
