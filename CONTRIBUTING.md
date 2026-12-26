# Contributing

1. **Branch** from `main`: `type/short-description` (e.g. `fix/sort-tests-empty-prices`). One topic per branch.
2. **Write the test** to the standards in `docs/standards/automation-standards.md`, considering the cases in `docs/standards/scenario-catalogue.md`.
3. **Prove it can fail**, then run `make test-pr` and `make lint`.
4. **Open a PR** using the template: what, why (requirement, ticket, spec section), how you tested, risks. Keep it under about 400 changed lines.
5. **Review** follows `docs/standards/review-guide.md`. Reply to every comment; resolve conversations.
6. **Squash merge**, add a line to `CHANGELOG.md`, delete the branch.

When a requirement changes, follow `docs/standards/change-process.md`. Repo settings that back this up are in `docs/standards/github-settings.md`.
