# Automation code standards

These are the rules every automated test in this repo must meet before it is merged.
The short version: **a test is only useful if it fails when the product is broken, and passes when it isn't.**
Everything below protects that.

Think of a smoke alarm. One that never beeps is worse than none, because you trust it.
One that beeps every time you make toast gets its battery taken out. A good test is the alarm
that beeps only when there is a fire.

## 1. Tests must be able to fail (no false passes)

| Rule | Why | Example of the trap |
|---|---|---|
| Prove every new or changed test can fail: break the expected result or the product on purpose, watch it go red, then put it back. Say how in the PR. | A test that has never failed has never been tested. | A sort check on an empty list passes, because `[]` equals `[]` sorted. |
| Before comparing, assert the thing you compare is really there: count > 0, values are real numbers or text, one per item. | Most silent passes come from reading nothing. | Prices failed to load, the test read zero prices and still said "sorted". |
| After an interruption (offline, background, call), assert it **actually happened** before checking the app's reaction. | Some tools ignore commands on some platforms and still report success. | Maestro's `setAirplaneMode` passes but does nothing on iOS. |
| Never put an assertion inside `if`, `try/catch` or a loop that can run zero times. | The assertion may simply never run. | `for (const row of rows) expect(row)…` with no rows. |
| Never catch an error just to keep the test green. Let it fail with a clear message. | Hidden errors become hidden bugs. | `try { await click() } catch {}` |
| A demo, skip or "known issue" switch must be narrow and visible: scoped to one site or test, with a reason and a ticket. | Wide switches quietly turn off real checks. | A "demo mode" that also relaxed checks on the real app. |
| `test.skip` / `test.fixme` need a reason and a ticket in the same line. | A skipped test is a missing test; someone must own bringing it back. | `test.fixme(true, 'ABC-123: checkout button moved')` |

## 2. Stable, not flaky

- **No fixed waits.** No `sleep`, `waitForTimeout` or `Thread.sleep`. Wait for a visible state with `expect(...)`.
- **Own your data.** Each test creates what it needs and cleans it up. Never depend on another test, on run order, or on data someone else made.
- **Use IDs the system returns,** never assumed ids like "user 1".
- **Stable selectors only,** in this order: role, label, test id, text. Never CSS classes, XPath or screen positions.
- **Flaky policy:** a test that passes only on retry is reported as *flaky*, not *passed*. Quarantine it (tag `@quarantine`, skip with a ticket), fix the cause within a set date, or delete it. Never fix flakiness by adding retries or longer timeouts.
- **Same result everywhere:** a test must pass the same way on a laptop and in CI (`make` targets are the single source of commands).

## 3. Clean and readable

- **One behaviour per test,** named as a sentence about the user: `keeps quiz answers after losing connection`, not `test_quiz_3`.
- **A short guide comment** above each test or helper that says *why* it exists in plain English (the risk, ticket or requirement ID), not *what* each line does.
- **Selectors live in Page Objects** (web) or shared flows (mobile), never in the test body.
- **No dead code,** commented-out blocks, unused helpers or helpers used once. Delete; Git remembers.
- **Small functions, clear names.** If a reader needs to scroll to understand a test, split it.
- **Messages on assertions** that would otherwise be unclear: `expect(prices.length, 'no prices were read').toBeGreaterThan(1)`.
- **If you can't explain a line, don't merge it.** This applies to code written by people and by AI.

## 4. Secure

- No passwords, tokens, keys, OTPs, private URLs or customer data in code, test files, screenshots, traces or commit messages. Use `.env` locally and GitHub secrets in CI.
- Test accounts are test-only and have the least access the test needs.
- Traces, videos and screenshots can capture typed passwords: keep them out of public places, and keep retention short.
- Load and security tools only run against systems we own or have written permission to test. Production is manual, read-only and only with the SQA Manager's go-ahead.
- Pin third-party code: GitHub Actions by commit SHA, tools by version (and checksum where downloaded).

## 5. Optimised

- Test at the **lowest level that can catch the bug:** unit, then API, then web or mobile. Use the UI only for what only the UI can show.
- **Rank scenarios by risk** (impact × likelihood). Automate the high-risk flows first; leave rare oddities to exploratory testing.
- **Smoke on every PR** (minutes), full regression nightly.
- Log in through the API or a saved session where possible, not through the login screen in every test.

## 6. Evidence

Every failure leaves enough to understand it without re-running: the assertion message, a screenshot, a trace or log, and the environment (build, device, browser). See `docs/templates/bug-report.md`.
