# Public readiness checklist

This checklist is for the repository owner. These settings live in GitHub's
web UI or API. They are **not** changed by the public-readiness pull request.

Repository: `NumidiaLive/MyPowershellTemplates`  
Owner: `NumidiaLive` (Geoffrey)  
Current visibility: **private**. Do not make the repository public until this
list is done.

Related documents:

- [RELEASE-GUIDE.md](RELEASE-GUIDE.md)
- [VERSION-CONTROL-FLOW.md](VERSION-CONTROL-FLOW.md)
- [SECURITY.md](../SECURITY.md)

## Who can merge

This is a personal repository, not an organization.

- Only collaborators with **write** access (today: the owner) can merge.
- AI agents, including the Cursor GitHub app, act **through the owner's
  GitHub account**. They do not get a separate merge identity.
- The protection that matters is therefore: a required pull request, required
  status checks, no bypass, and a `production` environment reviewer on the
  Gallery publish job.

Do not rely on "the agent will not merge" as a control. Enforce the merge
rules on `main`.

## Current state observed while preparing this checklist

These observations can go stale. Re-check them before going public.

- `main` and `dev` both report `protected: true`.
- Classic branch-protection details could not be read with the automation
  token (`Resource not accessible by integration`). Confirm the required
  checks in the UI.
- Repository rulesets API returned an empty list.
- Merge settings currently allow merge commits, squash, **and** rebase.
  Squash and rebase must be turned off.
- Environment `production` exists, but `protection_rules` is empty and
  `deployment_branch_policy` is null. Add the owner as a required reviewer
  and restrict deployments to `main`.
- v1.5.0 pull request #24 was squash-merged by mistake. Keep merge commits
  as the only allowed method.

## 1. Protect `main`

The exact settings currently applied to `main`, `dev`, and `production`, with
commands to check and re-apply them, are in
[BRANCH-PROTECTION.md](BRANCH-PROTECTION.md).

Use a ruleset or classic branch protection. Required outcome:

- Require a pull request before merging
- Require these status checks, **exactly** as named in `ci-cd.yml`:
  - `Test on PowerShell 5.1 - windows-latest`
  - `Test on PowerShell 7.x - windows-latest`
  - `Test on PowerShell 7.x - ubuntu-latest`
  - `Test on PowerShell 7.x - macos-latest`
  - `Build Module`
  - `Security Scan`
- Include administrators / do not allow bypass
- Block force pushes
- Block deletions
- Require conversation resolution
- **Leave "Require linear history" OFF.** This repository uses merge commits
  for `dev` → `main`. Linear history would forbid those merge commits.

### Click path (classic protection)

1. **Settings → Branches** (or **Settings → Rules → Rulesets**)
2. Edit the `main` rule
3. Enable the items above
4. Save

### `gh api` examples

Read current protection (owner token with admin rights):

```bash
gh api repos/NumidiaLive/MyPowershellTemplates/branches/main/protection
gh api repos/NumidiaLive/MyPowershellTemplates --jq '{allow_merge_commit,allow_squash_merge,allow_rebase_merge}'
```

Classic protection payload (review before sending; this replaces the
protection object):

```bash
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/branches/main/protection \
  --input - <<'EOF'
{
  "required_status_checks": {
    "strict": true,
    "contexts": [
      "Test on PowerShell 5.1 - windows-latest",
      "Test on PowerShell 7.x - windows-latest",
      "Test on PowerShell 7.x - ubuntu-latest",
      "Test on PowerShell 7.x - macos-latest",
      "Build Module",
      "Security Scan"
    ]
  },
  "enforce_admins": true,
  "required_pull_request_reviews": {
    "required_approving_review_count": 0,
    "dismiss_stale_reviews": false,
    "require_code_owner_reviews": false
  },
  "restrictions": null,
  "required_linear_history": false,
  "allow_force_pushes": false,
  "allow_deletions": false,
  "required_conversation_resolution": true
}
EOF
```

`required_approving_review_count` can stay `0` on a personal repository where
the owner is the only writer. The required pull request plus required checks
still block a direct push. If you add collaborators later, raise the review
count.

Rulesets are easier for Scorecard to read with the default `GITHUB_TOKEN`.
If you keep classic protection, Scorecard's Branch-Protection check may need
a fine-grained token stored as `SCORECARD_TOKEN`. Prefer a ruleset if you
create new protection.

Protect `dev` as well: require a pull request and the test/build checks.
`Security Scan` does not run on `dev` pull requests.

## 2. Allow merge commits only

v1.5.0 showed why squash is dangerous here: it rewrote history and made
`git log v1.5.0..dev` look as if already-released commits were new.

### Click path

1. **Settings → General**
2. Under **Pull Requests**:
   - Enable **Allow merge commits**
   - Disable **Allow squash merging**
   - Disable **Allow rebase merging**
3. Save

### `gh api`

```bash
gh api -X PATCH repos/NumidiaLive/MyPowershellTemplates \
  -F allow_merge_commit=true \
  -F allow_squash_merge=false \
  -F allow_rebase_merge=false
```

Every `main` merge then uses **Create a merge commit**:

```bash
gh pr merge <number> --merge
```

## 3. Protect the `production` environment

The Gallery `publish` job sets `environment: production`.

### Click path

1. **Settings → Environments → production**
2. Enable **Required reviewers** and add `NumidiaLive`
3. Enable **Prevent self-review** only if a second trusted reviewer exists;
   on a single-owner repository the owner must still be able to approve
4. Under **Deployment branches and tags**, choose **Selected branches and
   tags** and add `main`
5. Save

### `gh api`

Look up the owner's numeric user id if needed:

```bash
gh api user --jq '{login:.login,id:.id}'
```

Then set reviewers and restrict deployments to `main` (replace `USER_ID`):

```bash
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/environments/production \
  --input - <<'EOF'
{
  "wait_timer": 0,
  "prevent_self_review": false,
  "reviewers": [
    { "type": "User", "id": USER_ID }
  ],
  "deployment_branch_policy": {
    "protected_branches": false,
    "custom_branch_policies": true
  }
}
EOF

gh api -X POST repos/NumidiaLive/MyPowershellTemplates/environments/production/deployment-branch-policies \
  -f name='main' -f type='branch'
```

Confirm:

```bash
gh api repos/NumidiaLive/MyPowershellTemplates/environments/production
```

## 4. Secret scanning and push protection

Free for public repositories.

### Click path

1. **Settings → Code security**
2. Enable **Secret scanning**
3. Enable **Push protection**

### `gh api`

```bash
gh api -X PATCH repos/NumidiaLive/MyPowershellTemplates \
  --input - <<'EOF'
{
  "security_and_analysis": {
    "secret_scanning": { "status": "enabled" },
    "secret_scanning_push_protection": { "status": "enabled" }
  }
}
EOF
```

Private repositories need GitHub Secret Protection / Advanced Security for
these features. Enable them when the repository becomes public if the API
rejects the change while it is still private.

## 5. Private vulnerability reporting

### Click path

1. **Settings → Code security**
2. Enable **Private vulnerability reporting**

### `gh api`

```bash
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/private-vulnerability-reporting
```

Reporters then use **Security → Advisories → Report a vulnerability**, as
described in [SECURITY.md](../SECURITY.md).

## 6. Dependabot alerts and security updates

`.github/dependabot.yml` already opens weekly GitHub Actions update pull
requests against `dev`. Also turn on alerts:

### Click path

1. **Settings → Code security**
2. Enable **Dependabot alerts**
3. Enable **Dependabot security updates**

### `gh api`

```bash
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/vulnerability-alerts
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/automated-security-fixes
```

## 7. Restrict GitHub Actions

### Click path

1. **Settings → Actions → General**
2. Under **Actions permissions**, choose **Allow NumidiaLive actions and
   reusable workflows** or **Allow select actions**, and allow:
   - actions created by GitHub
   - verified creators
   - the third-party actions this repository pins:
     - `dorny/test-reporter`
     - `microsoft/psscriptanalyzer-action`
     - `ossf/scorecard-action`
3. Under **Workflow permissions**, select **Read repository contents and
   packages permissions** (read-only default token)
4. Save

### `gh api`

```bash
gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/actions/permissions \
  -f enabled=true \
  -f allowed_actions=selected

gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/actions/permissions/selected-actions \
  --input - <<'EOF'
{
  "github_owned_allowed": true,
  "verified_allowed": true,
  "patterns_allowed": [
    "dorny/test-reporter@*",
    "microsoft/psscriptanalyzer-action@*",
    "ossf/scorecard-action@*"
  ]
}
EOF

gh api -X PUT repos/NumidiaLive/MyPowershellTemplates/actions/permissions/workflow \
  -f default_workflow_permissions=read \
  -F can_approve_pull_request_reviews=false
```

Workflows that need more than read (tag push, GitHub Release, SARIF upload,
Scorecard publish) already declare those permissions on the job.

## 8. Require approval for outside collaborators

Fork pull requests from first-time contributors should not run workflows
until the owner approves them.

### Click path

1. **Settings → Actions → General**
2. Under **Fork pull request workflows from outside collaborators**, choose
   **Require approval for all outside collaborators**
3. Save

## 9. Code scanning notes

After the repository is public:

- `psscriptanalyzer.yml` uploads SARIF. Alerts appear under
  **Security → Code scanning**. While the repository is private, that upload
  step is skipped so CI stays green.
- `scorecard.yml` runs on `main` only when the repository is public, publishes
  results, and feeds the OpenSSF badge.

Enable any remaining code-scanning defaults the UI offers. CodeQL is optional
for this PowerShell repository; PSScriptAnalyzer SARIF is the language-specific
scan.

## Go-public checklist

Do these in order. This pull request does not perform them.

1. Remove the Tower-Media self-hosted runner for this repository. On Tower-Media run `tower-runner.sh remove NumidiaLive/MyPowershellTemplates`, and remove this repository from that runner's PAT. Confirm no workflow uses a `self-hosted` or `tower-media` label.
2. The owner switches repository visibility to public.
3. Apply `production` environment protection: required reviewer `NumidiaLive`, `prevent_self_review` false, `can_admins_bypass` false, and deployment branches limited to `main`.
4. Enable Scorecard and confirm the Scorecard workflow can publish.
5. Open the `dev` → `main` release pull request for 2.0.0, wait for the required checks, and merge with a merge commit.

## 10. Final pre-public sweep

Do this immediately before changing visibility.

### Search git history for secrets

```bash
# Install: https://github.com/gitleaks/gitleaks
gitleaks detect --source . --verbose --redact
gitleaks detect --source . --log-opts="--all" --verbose --redact
```

If gitleaks reports a real secret, rotate it first. History rewriting is a
separate, owner-approved operation.

Also scan the working tree:

```bash
git grep -n -I -E 'PSGALLERY_API_KEY|BEGIN (RSA |OPENSSH )?PRIVATE KEY|ghp_[A-Za-z0-9]{20,}|github_pat_'
```

### Review repository files

- [ ] [LICENSE](../LICENSE) is the MIT license you intend to publish
- [ ] [CODEOWNERS](../.github/CODEOWNERS) contains `* @NumidiaLive`
- [ ] [CONTRIBUTING.md](../CONTRIBUTING.md) matches the `dev` / `main` flow
- [ ] [SECURITY.md](../SECURITY.md) is present
- [ ] Issue templates and the pull request template are present
- [ ] README badges point at this repository
- [ ] No `.env`, key, or token files are tracked (`git ls-files`)

### Make the repository public

Only after the items above:

1. **Settings → General → Danger Zone → Change repository visibility**
2. Choose **Public**
3. Confirm the repository name

Then:

```bash
gh workflow run "Scorecard supply-chain security" --ref main
gh run list --workflow=scorecard.yml --limit 3
```

The OpenSSF badge and code scanning alerts populate after those public runs.

## After going public

- Confirm the six required checks still pass on a `dev` → `main` pull request
- Confirm a Gallery dispatch waits for `production` approval
- Confirm Dependabot opens GitHub Actions updates against `dev`
- Confirm secret scanning is active
- Do not add `PSScriptAnalyzer SARIF` or `Scorecard analysis` as required
  checks unless you also update this document and the release guide
