# Keeping tests up to date when requirements change

Requirements change. Tests must follow without breaking other tests or failing silently, and anyone must be
able to see **what changed, when, by whom, and why**.

It's like updating a family recipe: you don't scribble over the old card. You write a new card,
mark the old one "replaced by card 14", and note who changed it and why ("less salt, doctor's advice").

## Where the "who, when, why" lives

| Question | Answer comes from |
|---|---|
| Who changed it, and when | Git: the commit author and date. Never add these by hand to the code. |
| Why | The PR: reason, ticket, requirement ID and spec section or Figma frame (the PR template asks). |
| Which requirement it checks | The test's ID tag and requirement ID, e.g. `@TC-000456` checking `REQ-000123`. |
| What changed in this release of the suite | `CHANGELOG.md`, one line per merged PR, grouped by version. |
| Which version of the suite ran | The git tag (e.g. `v1.4.0`) shown in the test report. |

## The flow for a changed requirement

1. **Spot it.** A spec, Figma or agreed decision changes, and the requirement is marked Outdated with a new Active one in its place (in your requirements list).
2. **Find the affected tests.** Search the repo for the old requirement ID; your test case list should show them too.
3. **Branch.** `test/REQ-000140-quiz-timer` from `main`. One requirement change per branch.
4. **Change the test, don't overwrite history.**
   - The behaviour changed: retire the old test (mark it Outdated in your test case list, delete or retag it in code) and add a new test with a new TC ID.
   - The test is still right but points at the old requirement: just update the requirement ID.
5. **Prove it.** The new test fails against the old behaviour (or a broken build) and passes against the new one.
6. **Run the neighbours.** Run the whole area's suite, not just the changed test, so nothing else breaks quietly.
7. **PR** with the reason, ticket, requirement ID, spec section, and the proof from step 5.
8. **Review and merge** (squash). Add the line to `CHANGELOG.md` under *Unreleased*.
9. **Release the suite.** When a batch is ready, tag a version (`v1.5.0`) and move *Unreleased* under it.

## Versioning the suite

We use semantic versions for the test suite itself:

- **Major** (`v2.0.0`): a change that needs people to act, e.g. new required environment variables or a new folder layout.
- **Minor** (`v1.5.0`): new tests or coverage.
- **Patch** (`v1.4.1`): fixes to existing tests, no new coverage.

## Changes that must never happen quietly

- Deleting a test without saying which requirement lost coverage.
- Loosening an assertion (e.g. `toEqual` → `toContain`) without a reason in the PR.
- Adding a skip, retry, or longer timeout to make a red test green.
- Changing shared helpers or Page Objects without running every suite that uses them.
