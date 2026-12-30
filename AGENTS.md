# Instructions for AI coding agents

This file is read by AI coding tools (OpenAI Codex, Cursor, Gemini CLI and others that support AGENTS.md).
Claude Code reads it through `CLAUDE.md`. Keep one set of rules here so every tool behaves the same.

## What this repo is
A QA starter pack. Ten kinds of testing run as one pipeline:
static and code security → unit → backend → API → web → end-to-end → mobile → load → app security → AI evals.
`make help` lists every command. `docs/walkthrough.md` explains each stage.

## Layout
| Path | Contents |
| --- | --- |
| `services/go-tasks` | Sample Go API (main stack). Unit tests: `tasks_test.go`. Backend tests: `server_test.go` |
| `services/node-tasks` | Same API in TypeScript (Express). Tests in `tests/` with Vitest + Supertest |
| `services/python-tasks` | Same API in Python (FastAPI). Tests in `tests/` with pytest |
| `tests/api` | Playwright API tests (black-box, over HTTP) |
| `tests/web` | Playwright web tests: `pages/` (Page Objects), `specs/`, `fixtures.ts` |
| `tests/e2e` | Playwright end-to-end user journeys |
| `mobile/maestro` | Maestro flows for iOS and Android |
| `performance` | k6 load tests, Lighthouse budgets |
| `security` | ZAP rules, pen test checklist |
| `ai/evals` | promptfoo evals for AI features |
| `ai/prompts` | Reusable prompts for AI-assisted testing |

## Rules for writing tests
- **Go:** table-driven tests with `t.Run`; use `httptest` for handlers; run with `-race`. Unit tests are named `TestValidate*`/`TestStore*`, backend tests `TestServer*`.
- **TypeScript:** Vitest `it.each` tables; Supertest against `createApp()`, never a running port.
- **Python:** pytest with `@pytest.mark.parametrize`; mark files `unit` or `backend`.
- **Playwright:** import `test`/`expect` from `tests/web/fixtures.ts`. Selectors in this order: `getByRole`, `getByLabel`, `getByTestId`, `getByText`. Never CSS classes or XPath. All selectors live in Page Objects, not specs.
- **Tags:** `@smoke` for the few critical checks that run on every pull request; `@a11y`, `@visual` where relevant.
- **Independence:** every test creates its own data and never depends on another test or on run order. Use ids returned by the API, never assumed ids.
- **No fixed waits:** never `waitForTimeout` or `sleep`; wait for a visible state with `expect(...)`.
- **Maestro:** use `${APP_ID}`, `${TEST_USER}`, `${TEST_PASSWORD}`; prefer `id:` selectors.
- **Secrets:** never write real credentials, tokens or customer data into files. Use `.env` locally and GitHub secrets in CI.
- **Security and load tools:** only point them at the local sample service or systems the user confirms they own.

## Standards
Every test must meet `docs/standards/automation-standards.md`. Above all: prove each new or changed test can
fail (break it on purpose, watch it go red), and never compare an empty result. Reviews follow
`docs/standards/review-guide.md`; requirement changes follow `docs/standards/change-process.md`.

## How to work
1. Read the requirement or test cases first (often in `docs/` or pasted by the user).
2. List scenarios with `docs/standards/test-design.md`: groups, both sides of every edge, combinations, refused status
   changes, and the gaps in the requirement. If the requirement is unclear, ask before writing code.
3. Write the tests, then run them with the `make` targets (`make test-unit`, `make test-api`, `make test-web-pr`).
   Every check is defined once in the Makefile and CI calls the same targets: never add a test command to a
   workflow without adding it to the Makefile, and run `make check-tooling` after changing either.
4. If a test fails because of a real product bug, don't change the test to pass: report the bug using `docs/templates/bug-report.md`.
5. Before finishing, run `make lint` and the tests you touched. Say exactly what you ran and what passed.

## When asked to triage a failure
Run `make results` first: it lists every suite as passed, flaky, failed, blocked or skipped. Then read the suite's files:
`reports/junit/<suite>.xml`, `reports/playwright/<suite>/`, `reports/playwright-artifacts/<suite>/` (traces,
screenshots, videos) and the Maestro output. A **blocked** test never reached its assertion: fix the environment, don't
touch the test. Classify the failure as
product bug, test bug, flaky test or environment problem, and give the evidence. For flaky tests, find the root
cause; don't just add retries or longer timeouts.
