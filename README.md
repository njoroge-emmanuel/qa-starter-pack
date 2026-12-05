# QA Starter Pack

One repo, one pipeline, ten kinds of testing, all with free tools.
It works on day one: the samples test a small API in this repo and a public practice shop.
Then you point each stage at your own product.

## Quick start (Mac)

```bash
# 0. Install Xcode from the Mac App Store and open it once. Then:
gh repo clone njoroge-emmanuel/qa-starter-pack && cd qa-starter-pack
make setup      # installs everything (45-90 min, safe to re-run)
# open a NEW Terminal window, cd back into the folder, then:
make verify     # checks every tool
make test-pr    # runs the pull request pipeline (~5 min)
make report     # opens the results
```

New here? Follow **[docs/walkthrough.md](docs/walkthrough.md)**. It takes you through every step.

## The pipeline

```mermaid
flowchart LR
  S1[1 Code checks] --> S2[2 Unit] --> S3[3 Backend] --> S4[4 API]
  S4 --> S5[5 Web] & S6[6 End-to-end]
  S5 & S6 -. nightly .-> S7[7 Mobile] & S8[8 Load] & S9[9 Security] & S10[10 AI]
```

Fast tests run first, and each stage starts only if the one before it passed.

| Stage | Checks | Tools | Command | In CI |
| --- | --- | --- | --- | --- |
| 1 Code checks | Formatting, types, leaked secrets, risky code, vulnerable packages | gofmt, tsc, Gitleaks, Semgrep, Trivy, govulncheck | `make lint` `make security-code` | Every PR |
| 2 Unit | Single functions (Go, TypeScript, Python) | go test, Vitest, pytest | `make test-unit` | Every PR |
| 3 Backend | Service routes and errors, in memory | httptest, Supertest, TestClient | `make test-backend` | Every PR |
| 4 API | The API over HTTP, like a real client | Playwright | `make test-api` | Every PR |
| 5 Web | Pages in 5 browser profiles, accessibility, visuals | Playwright, axe | `make test-web` | PR: smoke · Nightly: all |
| 6 End-to-end | Whole user journeys | Playwright | `make test-e2e` | Every PR |
| 7 Mobile | iOS and Android apps | Maestro | `make test-mobile` | Nightly (switch on) |
| 8 Load and performance | Speed under traffic, page speed | k6, Lighthouse | `make test-load` `make test-perf-web` | Nightly |
| 9 Security / pen testing | Attacks on the running app, mobile app scan | OWASP ZAP, MobSF | `make security-app` | Nightly |
| 10 AI | AI feature quality and safety; AI agents that help write tests | promptfoo, any AI coding tool | `make test-ai-evals` | Nightly (switch on) |

`make help` lists every command.

## What's where

| Folder | Contents |
| --- | --- |
| `docs/` | **Walkthrough**, test strategy, checklists, templates |
| `setup/` | Install and verify scripts, list of tools |
| `services/` | Sample Tasks API in Go, TypeScript and Python, with unit and backend tests |
| `tests/` | API, web and end-to-end tests (Playwright) |
| `mobile/` | iOS and Android tests (Maestro) |
| `performance/` | Load tests (k6) and page speed budgets (Lighthouse) |
| `security/` | ZAP rules and the manual pen test checklist |
| `ai/` | AI feature evals and ready-made prompts for AI coding tools |
| `.github/` | Pipeline, nightly, setup-check and screenshot-approval workflows, Dependabot, bug form |

## Tools and licences

All free. All open source except Xcode and Android Studio (free, and the only way to run iOS simulators and the official Android emulator).

| Tool | Licence | | Tool | Licence |
| --- | --- | --- | --- | --- |
| [Playwright](https://playwright.dev) | Apache 2.0 | | [Gitleaks](https://github.com/gitleaks/gitleaks) | MIT |
| [Vitest](https://vitest.dev) | MIT | | [Semgrep CE](https://github.com/semgrep/semgrep) | LGPL 2.1 |
| [pytest](https://pytest.org) | MIT | | [Trivy](https://trivy.dev) | Apache 2.0 |
| [Maestro](https://maestro.dev) | Apache 2.0 | | [OWASP ZAP](https://www.zaproxy.org) | Apache 2.0 |
| [axe-core](https://github.com/dequelabs/axe-core) | MPL 2.0 | | [MobSF](https://github.com/MobSF/Mobile-Security-Framework-MobSF) | GPL 3.0 |
| [k6](https://k6.io) | AGPL 3.0 | | [promptfoo](https://www.promptfoo.dev) | MIT |
| [Lighthouse](https://github.com/GoogleChrome/lighthouse) | Apache 2.0 | | [Colima](https://github.com/abiosoft/colima) | MIT |

GitHub Actions is free for public repos and includes free monthly minutes for private repos.
The AI evals call a paid AI API, so they stay off until you add a key.

> Only run load tests and security scans against systems you own or have written permission to test.
