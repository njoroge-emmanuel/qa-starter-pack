# GitHub settings checklist

These settings live in GitHub, not in files, so a repo admin sets them once.
Each one stops a mistake from reaching `main`.

## Ruleset for `main` (Settings › Rules › Rulesets)

- [ ] Require a pull request before merging, with **1 approval**
- [ ] Dismiss approvals when new commits are pushed
- [ ] Require review from Code Owners (`.github/CODEOWNERS`)
- [ ] Require conversation resolution before merging
- [ ] Require status checks to pass: the PR pipeline jobs
- [ ] Require branches to be up to date before merging
- [ ] Block force pushes and deletions
- [ ] Require linear history (squash merges)

## General (Settings › General)

- [ ] Allow squash merging only; default message: PR title and description
- [ ] Automatically delete head branches after merge
- [ ] Always suggest updating pull request branches

## Security (Settings › Code security)

- [ ] Dependabot alerts and security updates on
- [ ] Secret scanning and push protection on
- [ ] Code scanning (CodeQL) on for TypeScript, Python and Go

## Actions (Settings › Actions)

- [ ] Workflow permissions: read-only by default
- [ ] Require approval for workflows from outside contributors
- [ ] Artifact retention: 14 days or less (traces and screenshots can contain typed values)

## Naming

| Thing | Pattern | Example |
|---|---|---|
| Branch | `type/short-description` | `fix/sort-tests-empty-prices`, `test/REQ-000140-quiz-timer` |
| Commit / PR title | Conventional Commits | `fix(web): fail sort tests when no prices are read` |
| Labels | `type:`, `area:`, `risk:` | `type:bug`, `area:mobile`, `risk:high` |
| Release | Semantic version tag | `v1.5.0` |

Branch types: `feat`, `fix`, `test`, `refactor`, `docs`, `ci`, `chore`.
