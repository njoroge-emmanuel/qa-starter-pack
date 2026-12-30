# Changelog

One line per merged pull request, newest first. Versions follow `docs/standards/change-process.md`.

## Unreleased

### Fixed
- Web: sort tests fail when no prices are read, or when sorting drops or changes a price, instead of passing on an empty list.
- Web: accessibility demo mode applies only to the practice shop; any other site fails on serious issues.
- Mobile: the background test resumes the running app instead of restarting it.
- Reports: mobile results are written to `reports/junit/`, so `make results` includes them.
- Python sample: a priority of `0`, `false`, `[]` or `{}` is now rejected instead of being saved as "medium".
- Python sample: a title with a broken character is now rejected. Before, it crashed the service and broke the task list for everyone.

### Added
- Docs: test design guide (`docs/standards/test-design.md`): which cases to write, the quality bar for one case, and how to spot gaps in a requirement.
- Reports: a Flaky column. Tests that pass only on retry are listed under "Needs attention".
- Docs: automation standards, review guide, change process, scenario catalogue and GitHub settings (`docs/standards/`).
- PR template asks for the requirement, ticket, spec section and proof that tests can fail; CODEOWNERS.
- Docs: the README links to the standards and the contributing guide, and the walkthrough explains flaky results.

### Changed
- Web: remaining inline selectors moved into Page Objects.
- CI: every merge to `main` keeps its own pipeline run, so a broken merge is easy to find.
- CI: tool versions are pinned in one file, `scripts/tool-versions.env`, so a new release can't change results overnight.
- Docs: the standards now use general terms, so any team can follow them.
