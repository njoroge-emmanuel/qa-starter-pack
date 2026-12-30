# QA Starter Pack 🧪

A free, open-source testing pipeline that brings every layer of QA into one place:
unit, backend, API, web, end-to-end, accessibility, visual, mobile, performance,
security and AI testing.

Clone it, point it at your app, and you have a working QA pipeline on day one.
It ships with three sample services (Go, Node and Python) and a public practice shop
as the default target, so everything runs before you change a single line.

## Why this exists

Most teams know they *should* test at every layer, but wiring it all together takes
weeks and the tools are scattered. This pack gives you a ready-made, followable
structure built only on free and open-source tools, plus the checklists and templates
a QA team uses every day.

## What's inside

| Layer | Tools | Where |
|---|---|---|
| Lint & types | TypeScript (`tsc`) | `make lint` |
| Code security | Gitleaks, Semgrep, Trivy, govulncheck | `make security-code` |
| Unit | Vitest, Go `testing`, pytest | `services/` |
| Backend | Supertest, Go and Python service tests | `services/` |
| API | Playwright API testing (OpenAPI spec included) | `tests/api/` |
| Web | Playwright: Chromium, Firefox, WebKit, mobile Safari, mobile Chrome | `tests/web/` |
| Accessibility | axe-core | `make test-a11y` |
| Visual regression | Playwright screenshots, reviewed by pull request | `tests/web/specs/` |
| End-to-end | Playwright user journeys | `tests/e2e/` |
| Mobile | Maestro (Android emulator and iOS Simulator) | `mobile/maestro/` |
| Load | k6 (smoke, load, stress, spike, soak profiles) | `performance/k6/` |
| Page speed | Lighthouse budgets | `performance/lighthouse/` |
| App security | OWASP ZAP API scan + pen-test checklist | `security/` |
| AI testing | promptfoo evals + ready-to-use QA prompts | `ai/` |

## Getting started (macOS)

```bash
git clone https://github.com/njoroge-emmanuel/qa-starter-pack.git
cd qa-starter-pack
bash setup/install-mac.sh     # installs everything from setup/Brewfile
bash setup/verify.sh          # confirms every tool is ready
cp .env.example .env          # add your own values
```

Out of the box, web and E2E tests run against a public practice shop
(saucedemo.com). Set `BASE_URL` in `.env` to test your own app.

## Running tests

```bash
make lint                # types and lint
make test-unit           # unit tests
make test-backend        # backend service tests
make test-api            # API tests
make test-web-pr         # what a pull request runs: smoke + accessibility, one run
make test-web            # all five browser profiles
make test-e2e            # end-to-end journeys
make test-load PROFILE=smoke   # k6: smoke | load | stress | spike | soak
make test-perf-web       # Lighthouse page-speed budgets
make security-code       # secrets, code and dependency scans
make security-app        # OWASP ZAP scan
make test-ai-evals       # AI evals (needs an API key)
make results             # every suite: passed, flaky, failed, blocked, skipped
make report SUITE=web-pr # open one suite's Playwright HTML report
```

`make test-pr` and `make test-nightly` run exactly what the GitHub workflows run; `make check-tooling` fails if
they ever drift apart.

## The CI pipeline

Every pull request and every merge to `main` runs the pipeline in GitHub Actions,
fastest stages first, so you get cheap feedback before slow tests run:

```
1 Lint ──┬─ 1 Code security
         └─ 2 Unit ── 3 Backend ── 4 API ──┬─ 5 Web
                                           └─ 6 End-to-end
```

- **Pull requests:** web runs smoke + accessibility in Chromium.
- **Main:** web runs all five browser profiles.
- **Nightly (Mon–Fri):** full browser + visual run, k6 load, Lighthouse, OWASP ZAP,
  and, when switched on, Android, iOS and AI evals.
- **Monthly:** the Mac setup script is tested on a clean machine, so new team
  members never hit a broken install.

Mobile and AI stages are off until you enable them with repository variables.
See the comments at the top of `.github/workflows/nightly.yml`.

## Beyond the tests

`docs/` holds the everyday QA toolkit: a test strategy, a walkthrough, checklists for
exploratory sessions, Figma reviews, requirement reviews and releases, and templates
for bug reports, test cases and release reports.

`ai/prompts/` has ready-to-use prompts for writing tests, triaging failures, reviewing
requirements, exploring an app and drafting bug and release reports.

New here? Start with [`docs/walkthrough.md`](docs/walkthrough.md).

## Our standards

A test is only useful if it fails when the product is broken. These short guides keep it that way:

- [Automation standards](docs/standards/automation-standards.md): what every test must do before it is merged
- [Review guide](docs/standards/review-guide.md): how to approve, question or block a change, calmly
- [Change process](docs/standards/change-process.md): how to update tests when requirements change
- [Test design](docs/standards/test-design.md): which cases to write: edges, combinations, refused status changes, gaps in the spec
- [Scenario catalogue](docs/standards/scenario-catalogue.md): calls, lost signal, the back button and other things real users do
- [GitHub settings](docs/standards/github-settings.md): the switches that protect `main`

[`CHANGELOG.md`](CHANGELOG.md) lists what changed.

## Contributing

Ideas, fixes and new test layers are welcome. [`CONTRIBUTING.md`](CONTRIBUTING.md) has the steps,
and there are templates for issues and pull requests.

## License

MIT: free to use, change and share.

---

Made by [Njoroge Emmanuel](https://www.linkedin.com/in/njoroge-emmanuel-2586b517a/) in Nairobi, Kenya.
Also building [ImaraAutomata](https://imaraautomata.dev/): catch it, prove it, ship it.
