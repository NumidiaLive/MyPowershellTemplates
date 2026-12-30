# Branch protection and merge settings

This page records how `main`, `dev`, and the `production` environment are
protected, why each setting exists, and how to check, re-apply, or
troubleshoot them. Settings were last applied on **30 December 2026**.

> **Merge every PR with "Create a merge commit".** It is the only merge
> method enabled in this repository.

## How work flows

```text
feature branch ──PR──▶ dev ──PR (merge commit)──▶ main ──dispatch──▶ PowerShell Gallery
```

- All work happens on feature branches and lands in `dev` through a pull request.
- `dev` goes to `main` through a reviewed pull request, merged with a merge commit.
- A release is dispatched from `main` only. See [RELEASE-GUIDE.md](RELEASE-GUIDE.md).

## Repository merge settings

**Settings → General → Pull Requests**

| Setting | Value | Why |
| --- | --- | --- |
| Allow merge commits | On | The only method we use. Keeps the real commit history and shows when each batch landed. |
| Allow squash merging | Off | Squashing rewrites history, so `dev` and `main` drift apart and PRs look unmerged. |
| Allow rebase merging | Off | Rewrites commit IDs. Not used here. |

GitHub will not let you turn off squash **and** rebase while any protected
branch has **Require linear history** on. See troubleshooting below.

## `main` (production)

Classic branch protection, **Settings → Branches → `main`**.

| Setting | Value | Why |
| --- | --- | --- |
| Require a pull request before merging | On, 0 approvals | Nothing reaches `main` without a PR. GitHub does not let you approve your own PR, so approvals stay at 0 on a solo repo. |
| Dismiss stale approvals on new commits | On | Any approval is reset when the PR changes. |
| Require status checks to pass | On | See the check list below. |
| Require branches to be up to date | On (strict) | The PR must be tested against the latest `main`. |
| Require conversation resolution | On | Review comments must be resolved before merge. |
| Require linear history | **Off** | Linear history forbids merge commits, which we use. |
| Do not allow bypassing (include administrators) | On | The rules apply to the owner and to AI agents acting through the owner's account. |
| Allow force pushes | Off | History on `main` can't be rewritten. |
| Allow deletions | Off | `main` can't be deleted. |

Required checks on `main` (from `.github/workflows/ci-cd.yml`):

- `Test on PowerShell 5.1 - windows-latest`
- `Test on PowerShell 7.x - windows-latest`
- `Test on PowerShell 7.x - ubuntu-latest`
- `Test on PowerShell 7.x - macos-latest`
- `Build Module`
- `Security Scan`

## `dev` (integration)

| Setting | Value | Why |
| --- | --- | --- |
| Require a pull request before merging | On, 0 approvals | Stops direct pushes, including from AI agents, so every change is tested first. |
| Require status checks to pass | On, not strict | Same tests as `main`, without forcing every PR to be rebased onto the latest `dev`. |
| Require linear history | Off | Merge commits are allowed. |
| Include administrators | On | Same rules for everyone. |
| Allow force pushes / deletions | Off | Protects shared history. |

Required checks on `dev`: the four `Test on PowerShell …` jobs and `Build Module`.
`Security Scan` is **not** required on `dev` because the workflow only runs it
for pushes and pull requests to `main`.

## `production` environment (PowerShell Gallery publish)

The `publish` job in `release.yml` uses `environment: production`.

**Current state:** no protection rules. GitHub's free plan does not allow
environment protection rules (required reviewers, deployment branches, wait
timers) on **private** repositories. The API answers HTTP 422.

Until then, `release.yml` itself refuses a manual dispatch unless it runs from
`refs/heads/main`, refuses a tag that isn't contained in `main`, and requires
the version to match `ModuleVersion`.

**Apply on the day the repository goes public:**

| Setting | Value |
| --- | --- |
| Required reviewers | `@NumidiaLive` |
| Prevent self-review | Off (you approve your own releases) |
| Allow administrators to bypass | Off |
| Deployment branches | Selected branches: `main` only |

```powershell
$repo = 'repos/NumidiaLive/MyPowershellTemplates'
@{
    reviewers                = @(@{ type = 'User'; id = 201693585 })   # NumidiaLive
    prevent_self_review      = $false
    can_admins_bypass        = $false
    deployment_branch_policy = @{ protected_branches = $false; custom_branch_policies = $true }
} | ConvertTo-Json -Depth 5 | gh api -X PUT "$repo/environments/production" --input -
gh api -X POST "$repo/environments/production/deployment-branch-policies" -f name=main -f type=branch
```

## Checking the current settings

```powershell
$repo = 'repos/NumidiaLive/MyPowershellTemplates'

# Merge methods
gh api $repo --jq '{merge: .allow_merge_commit, squash: .allow_squash_merge, rebase: .allow_rebase_merge}'

# Branch protection summary
foreach ($b in 'main', 'dev') {
    gh api "$repo/branches/$b/protection" --jq "{branch: \"$b\",
        pr_required: (.required_pull_request_reviews != null),
        strict: .required_status_checks.strict,
        checks: .required_status_checks.contexts,
        admins: .enforce_admins.enabled,
        linear: .required_linear_history.enabled,
        force_push: .allow_force_pushes.enabled,
        deletions: .allow_deletions.enabled}"
}

# Environment
gh api "$repo/environments/production" --jq '{rules: [.protection_rules[].type], branches: .deployment_branch_policy, admin_bypass: .can_admins_bypass}'
```

## Re-applying the settings

Use these if a setting is lost or changed by mistake. Each command replaces the
whole protection for that branch.

```powershell
$repo = 'repos/NumidiaLive/MyPowershellTemplates'
$tests = @(
    'Test on PowerShell 5.1 - windows-latest'
    'Test on PowerShell 7.x - windows-latest'
    'Test on PowerShell 7.x - ubuntu-latest'
    'Test on PowerShell 7.x - macos-latest'
    'Build Module'
)

# main
@{
    required_status_checks           = @{ strict = $true; contexts = $tests + 'Security Scan' }
    enforce_admins                   = $true
    required_pull_request_reviews    = @{ required_approving_review_count = 0; dismiss_stale_reviews = $true }
    restrictions                     = $null
    required_linear_history          = $false
    allow_force_pushes               = $false
    allow_deletions                  = $false
    required_conversation_resolution = $true
} | ConvertTo-Json -Depth 5 | gh api -X PUT "$repo/branches/main/protection" --input -

# dev
@{
    required_status_checks        = @{ strict = $false; contexts = $tests }
    enforce_admins                = $true
    required_pull_request_reviews = @{ required_approving_review_count = 0 }
    restrictions                  = $null
    required_linear_history       = $false
    allow_force_pushes            = $false
    allow_deletions               = $false
} | ConvertTo-Json -Depth 5 | gh api -X PUT "$repo/branches/dev/protection" --input -

# Merge methods: merge commits only
gh api -X PATCH $repo -F allow_merge_commit=true -F allow_squash_merge=false -F allow_rebase_merge=false
```

## Troubleshooting

**"You must select squashing or rebasing option" when unticking rebase or squash.**
A protected branch still has *Require linear history* on. Turn it off on
`main` and `dev`, then untick the merge method.

**The merge button only offers "Squash and merge" or "Rebase and merge".**
Same cause: linear history is on for the target branch, or merge commits are
disabled in repository settings.

**A PR is stuck on "Expected — Waiting for status to be reported".**
A required check name doesn't match a job name. Required checks match the job's
`name:` exactly, including matrix values, for example
`Test on PowerShell 7.x - ubuntu-latest`. If a job in `ci-cd.yml` is renamed,
update the required checks on both branches in the same change.

**`Security Scan` shows as skipped on a PR into `dev`.**
Expected. It only runs for `main`, and it is not required on `dev`.

**"Required status check is expected" on `main` but the PR is green.**
The branch is out of date (strict mode). Click **Update branch** on the PR and
let CI run again.

**`git push` to `dev` or `main` is rejected with "protected branch hook declined".**
Direct pushes are blocked. Push to a feature branch and open a PR.

**An AI agent (Cursor) pushed or opened a PR as you.**
Agents act through your GitHub account. They are held to the same rules: they
can open PRs but can't skip required checks. Only merge after you've tested the PR.

**Environment protection gives HTTP 422 "billing plan supports".**
Environment protection rules need a public repository (or a paid plan for
private ones). Apply them after the repository goes public.

## Related docs

- [RELEASE-GUIDE.md](RELEASE-GUIDE.md): the full release procedure
- [PUBLIC-READINESS.md](PUBLIC-READINESS.md): checklist before making the repository public
- [VERSION-CONTROL-FLOW.md](VERSION-CONTROL-FLOW.md): branching model
