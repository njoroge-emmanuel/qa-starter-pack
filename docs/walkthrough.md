# Walkthrough

This guide takes you from an empty Mac to a full testing pipeline, one step at a time.
Do **Part A** once. **Part B** explains each testing stage. Parts C to E are for reference when you need them.

| Part | What it covers | When to read it |
| --- | --- | --- |
| [A. Get started](#part-a-get-started) | Install, check, first run, GitHub, your own app | Once, in order |
| [B. The 10 stages](#part-b-the-10-stages) | Every type of testing, one section each | When you work on that stage |
| [C. How the automation fits together](#part-c-how-the-automation-fits-together) | Makefile, CI workflows, reports, updates | When you change the pipeline |
| [D. Routines](#part-d-routines) | Daily, per pull request, per release | Weekly |
| [E. Troubleshooting and known limits](#part-e-troubleshooting-and-known-limits) | Common failures and what this pack can't do | When something breaks |

---

## Part A. Get started

### Step 1. Install the tools (one time, 45 to 90 minutes)

| # | Do this | Why |
| --- | --- | --- |
| 1 | Install **Xcode** from the Mac App Store, then open it once | Needed for the iOS Simulator; it's too large to install from a script |
| 2 | Clone the repo: `gh repo clone njoroge-emmanuel/qa-starter-pack && cd qa-starter-pack` | Gets the code onto your Mac (`gh auth login` first if asked) |
| 3 | Run `make setup` | Installs every tool in `setup/Brewfile`, Maestro, project packages, and creates `.env` |
| 4 | Do the manual steps it prints at the end | Android Studio's first launch, a virtual phone, `colima start` |
| 5 | **Open a new Terminal window** | So the new PATH settings take effect |

> `make setup` is safe to run again. If it stops part-way (network drop, password prompt), run it again and it
> carries on from where it stopped.

### Step 2. Check the install

```bash
make verify
```

- ✓ ready · ✗ required and missing (the hint says how to fix it) · ○ optional, needed only for the stage named above it
- The command ends with "Core pipeline ready" when nothing required is missing.

### Step 3. Run the pipeline locally

```bash
make test-pr
```

This runs exactly what the Pipeline runs on a pull request: lint → pipeline self-checks → code security → unit →
backend → API → web smoke and accessibility → end-to-end. Everything should pass, because the samples test a sample
API in this repo and a public practice shop. Then see every result with `make results`, and open one suite's report
with `make report SUITE=web-pr`.

> `make test-pr` includes the code security scans, so Gitleaks, Semgrep, Trivy and govulncheck must be installed
> (`make setup` does it). A missing scanner stops the run; it is never counted as a pass.

### Step 4. Turn on the GitHub automation

The code is already on GitHub, so the workflows are live. Finish these settings once:

1. **Protect the main branch.** *Settings → Branches → Add branch ruleset* (or *Add rule*) for `main`:
   - Require a pull request before merging
   - Require status checks to pass → add **Pipeline result**
   - This makes the pipeline a real gate: nothing reaches `main` unless every stage passes.
2. **Turn on Dependabot alerts.** *Settings → Code security → Dependabot alerts: Enable.* (Version updates are already configured in `.github/dependabot.yml`.)
3. **Check Actions minutes.** Private repos get a free monthly allowance; macOS jobs use it about 10× faster than Linux jobs. The only macOS jobs here are the monthly setup check and iOS nightly (off by default).

### Step 5. Point it at your own product

Do this one stage at a time, keeping the pipeline green after each change.

| Stage | What to change | Where |
| --- | --- | --- |
| 2-3 | Copy the test patterns into your real service repos (Go, TypeScript or Python) | `services/*` show the patterns |
| 4 | Set `API_BASE_URL` to your staging API; copy `tasks.api.spec.ts` per resource | `.env`, `tests/api/` |
| 5-6 | Set `BASE_URL`, `TEST_USER`, `TEST_PASSWORD`, and `DEMO_MODE=false`; replace the Page Objects and specs | `.env`, `tests/web/`, `tests/e2e/` |
| 7 | Set `APP_ID`, `MOBILE_TEST_USER`, `MOBILE_TEST_PASSWORD`; replace the placeholder element ids | `.env`, `mobile/maestro/flows/` |
| 8-9 | Point load and security scans at **your staging** environment only | `make test-load`, `scripts/zap-api-scan.sh <url>` |
| 10 | Replace the sample prompt with your AI feature's real prompt | `ai/evals/` |

In GitHub, set the same values under *Settings → Secrets and variables → Actions*:

| Name | Type | Used by |
| --- | --- | --- |
| `BASE_URL` | Variable | Stages 5-6, Lighthouse |
| `DEMO_MODE` | Variable (`false` for your app) | Stage 5 accessibility |
| `TEST_USER`, `TEST_PASSWORD` | Secret | Stages 5-6 |
| `ENABLE_ANDROID` (`true`), `ANDROID_APK_URL`, `ANDROID_APP_ID` | Variables | Stage 7 nightly |
| `ENABLE_IOS` (`true`), `IOS_APP_ZIP_URL`, `IOS_BUNDLE_ID` | Variables | Stage 7 nightly |
| `MOBILE_TEST_USER`, `MOBILE_TEST_PASSWORD` | Secret | Stage 7 nightly |
| `ENABLE_AI_EVALS` (`true`) | Variable | Stage 10 nightly |
| `ANTHROPIC_API_KEY` or `OPENAI_API_KEY` | Secret | Stage 10 nightly |

> **Variables** are visible to anyone with repo access; **secrets** are hidden. Passwords and keys always go in secrets.
> Use dedicated test accounts, never a real person's account.

---

## Part B. The 10 stages

Every stage answers one question. Stages run fastest-first: a cheap test that fails early saves running the slow ones.

```mermaid
flowchart LR
  S1[1 Code checks<br/>lint + code security] --> S2[2 Unit] --> S3[3 Backend] --> S4[4 API]
  S4 --> S5[5 Web] & S6[6 End-to-end]
  S5 & S6 -. nightly .-> S7[7 Mobile] & S8[8 Load and performance] & S9[9 App security] & S10[10 AI evals]
```

| Stage | Answers the question | Tools | Command | Runs in CI |
| --- | --- | --- | --- | --- |
| 1 Code checks | Is the code clean, and free of secrets and known-vulnerable packages? | gofmt, go vet, tsc, Gitleaks, Semgrep, Trivy, govulncheck | `make lint`, `make security-code` | Every PR |
| 2 Unit | Does each function do the right thing on its own? | go test, Vitest, pytest | `make test-unit` | Every PR |
| 3 Backend | Do the service's routes, validation and errors work, from the inside? | httptest, Supertest, FastAPI TestClient | `make test-backend` | Every PR |
| 4 API | Does the API keep its contract when called over HTTP, like a real client? | Playwright API testing | `make test-api` | Every PR |
| 5 Web | Does each page work in every browser, for every user, and look right? | Playwright, axe-core | `make test-web` | PR: smoke + a11y · main and nightly: all browsers + visual |
| 6 End-to-end | Can a user complete a whole journey? | Playwright | `make test-e2e` | Every PR |
| 7 Mobile | Does the app work on iOS and Android? | Maestro, simulators, emulators | `make test-mobile` | Nightly (once switched on) |
| 8 Load and performance | Does it stay fast under real traffic? | k6, Lighthouse | `make test-load`, `make test-perf-web` | Nightly |
| 9 App security | Can an attacker break in? | OWASP ZAP, MobSF, manual checklist | `make security-app` | Nightly (ZAP) |
| 10 AI | Do AI features answer well and safely? Can AI speed up testing? | promptfoo; any AI coding agent | `make test-ai-evals` | Nightly (once switched on) |

The 10 types of testing you asked for, and where each one lives:

| Your list | Stage | Main folder |
| --- | --- | --- |
| 1. Test automation | All stages, tied together by Part C | `Makefile`, `.github/workflows/` |
| 2. Unit tests | 2 | `services/*/` (`*_test.go`, `tests/validate.test.ts`, `tests/test_validate.py`) |
| 3. Functional end-to-end tests | 6 | `tests/e2e/` |
| 4. API tests | 4 | `tests/api/` |
| 5. Backend tests | 3 | `services/*/` (`server_test.go`, `tests/app.test.ts`, `tests/test_api.py`) |
| 6. Load and performance tests | 8 | `performance/` |
| 7. Pen tests and cyber security tests | 1 (code) and 9 (running app) | `security/` |
| 8. Mobile tests, Android and iOS | 7 | `mobile/maestro/` |
| 9. Web tests | 5 | `tests/web/` |
| 10. AI-integrated tests | 10 | `ai/`, `AGENTS.md` |

Each stage below uses the same layout: **What it checks · Where it lives · Run it · Make it yours · Watch out for.**

### Stage 1. Code checks: lint and code security

**What it checks.** Before any test runs: is the code formatted and type-correct, are there passwords or keys
committed by mistake, are there risky code patterns, and do any packages have known vulnerabilities?

| Tool | Finds |
| --- | --- |
| gofmt, go vet, tsc | Formatting and type errors (Go, TypeScript); Python files are compile-checked |
| Gitleaks | Secrets in any commit, including old ones |
| Semgrep | Risky code (injection, weak crypto, unsafe input handling) using its free public rule set |
| Trivy | Packages with known HIGH or CRITICAL vulnerabilities (Go, npm, pip) |
| govulncheck | Go vulnerabilities your code actually calls (fewer false alarms than a plain package scan) |

**Where it lives.** The commands are in the `Makefile` (`lint`, `security-code`).

**Run it.** `make lint` then `make security-code`.

**Make it yours.** Add the same two targets to each of your real service repos. To silence a false alarm, use
Semgrep's `# nosemgrep` comment or a `.trivyignore` entry, always with a short reason.

**Watch out for.**
- A secret found by Gitleaks is already exposed, even after you delete it from the code. **Rotate it** (create a new one and revoke the old one), then clean it up.
- Trivy and Semgrep download rule and vulnerability data, so they need internet access.

### Stage 2. Unit tests

**What it checks.** One function at a time, with no network, database or server. These are the fastest and
cheapest tests, so most of your test cases belong here.

**Where it lives.**

| Language | Code under test | Unit tests | Style |
| --- | --- | --- | --- |
| Go | `services/go-tasks/tasks.go` | `tasks_test.go` | Table-driven, `t.Run`, run with `-race` |
| TypeScript | `services/node-tasks/src/validate.ts` | `tests/validate.test.ts` | Vitest, `it.each` tables |
| Python | `services/python-tasks/app/validate.py` | `tests/test_validate.py` | pytest, `@parametrize` |

All three test the same rules (title required, maximum 200 characters, priority from a fixed list), so you can
compare the patterns side by side.

**Run it.** `make test-unit`.

**Make it yours.** In your real services, put unit tests next to the code they test. For each rule, test the
valid case, the boundaries (exactly 200 and 201 characters) and each kind of invalid input. Every bug fix gets a new table row.

**Watch out for.**
- A test that needs a database or network isn't a unit test; it's slow and flaky. Move it to Stage 3.
- High coverage isn't the goal. A test with no meaningful assertion raises coverage and proves nothing.

### Stage 3. Backend tests

**What it checks.** The service from the inside, through its real HTTP routes: routing, input parsing, validation,
status codes, error messages and headers. Runs in memory, so it's still fast.

**Where it lives.** Go `server_test.go` (httptest) · TypeScript `tests/app.test.ts` (Supertest) · Python `tests/test_api.py` (TestClient).

**Run it.** `make test-backend`. The Go run also prints code coverage.

**Make it yours.** Add a backend test for every endpoint: the happy path, each validation error, not found,
wrong method, oversized body. If your service uses a database, run a real one in a container for these tests
(for example with [Testcontainers](https://testcontainers.com/), open source) rather than mocking it.

**Watch out for.**
- Each test must start with a fresh, empty state (the samples create a new app per test). Shared state makes tests pass or fail depending on order.

### Stage 4. API tests

**What it checks.** The API as a black box, over real HTTP, exactly as the mobile app or website calls it.
These tests only know the contract (`services/go-tasks/openapi.yaml`), not the language, so the same tests
work against any backend.

**Where it lives.** `tests/api/tasks.api.spec.ts`. The sample Go API starts automatically on port 8080.

**Run it.** `make test-api`.

**Make it yours.** Set `API_BASE_URL` to your staging API (the sample service then doesn't start). Copy the spec
file once per resource. For each endpoint, cover the success path, the response shape, every 4xx error and auth.

**Watch out for.**
- Never assume an id. Use the id the API returns, because tests run in parallel.
- Tests that create data on a shared staging environment should use clearly named test data, and clean up where the API allows.
- Error "port 8080 already in use": run `make service-stop`.

### Stage 5. Web tests

**What it checks.** Each page on its own: behaviour, validation, accessibility and appearance, in 5 browser
profiles (Chrome, Firefox, Safari engine, and mobile Safari and Chrome viewports).

**Where it lives.**

| Path | Contents |
| --- | --- |
| `tests/web/pages/` | Page Objects: all selectors and page actions, in one place per page |
| `tests/web/fixtures.ts` | Shared setup, such as `loggedIn` (starts a test already logged in) |
| `tests/web/specs/login.spec.ts`, `catalog.spec.ts` | Page behaviour |
| `tests/web/specs/accessibility.spec.ts` | WCAG 2.1 AA scan with axe |
| `tests/web/specs/visual.spec.ts` | Screenshot comparison |

**Run it.**

| Command | Runs |
| --- | --- |
| `make test-web-pr` | What a pull request runs: `@smoke` and `@a11y` together, in Chromium, as one run |
| `make test-web-smoke` | Only `@smoke` tests, in Chromium (fast) |
| `make test-web` | Everything except screenshots, in all 5 browser profiles |
| `make test-a11y` | Accessibility only |
| `make test-visual` | Screenshot comparison, in Chromium (one browser keeps one set of approved images) |
| `make codegen` | Opens a browser and records your clicks as test code, a quick way to start a new test |

**Make it yours.** Replace the Page Objects with your app's pages. Ask developers to add `data-testid` to key
elements, and change `testIdAttribute` in `playwright.config.ts` to match. Set `DEMO_MODE=false`.

**Watch out for.**
- **Visual baselines.** Screenshots are compared with approved images. Mac and Linux draw text slightly differently, so CI keeps its own `-linux.png` images and your Mac keeps `-darwin.png` ones. To create or refresh the CI images, run *Actions → Update visual baselines → Run workflow*. It pushes them to a branch; open the pull request, check each image and merge. Locally, the first `make test-visual` creates the Mac images; check them, then commit.
- **Accessibility.** Automated scans catch only part of accessibility problems. Also check by hand with the keyboard only, VoiceOver (Mac and iOS) and TalkBack (Android).
- **Flaky tests.** A test that passes on retry is marked "flaky" in the report. Fix the cause (usually a missing wait for a visible state) instead of adding retries.

### Stage 6. Functional end-to-end tests

**What it checks.** Whole business journeys from the user's point of view, across many pages: log in → add to
cart → check out → pay → log out. You need fewer of these than web tests, but each proves a complete flow works.

**Where it lives.** `tests/e2e/purchase.e2e.spec.ts`. Each journey is split into named `test.step`s, so the report
shows exactly which step broke.

**Run it.** `make test-e2e`.

**Make it yours.** List your product's 5 to 10 most important journeys (see `docs/test-strategy.md`) and write one
test each. Create test data through the API where possible; it's faster and more reliable than clicking through setup screens.

**Watch out for.**
- Don't turn every web test into an end-to-end test. Long journeys are slower and break more easily; keep them for the flows that matter most.

### Stage 7. Mobile tests, iOS and Android

**What it checks.** The real app on the iOS Simulator and Android emulator: launch, login, errors, going to the
background and back, and rotation.

**Where it lives.** `mobile/maestro/flows/smoke/` and `mobile/maestro/flows/regression/`. The same YAML flows run on both platforms.

**Run it.**
1. Open **one** device: `open -a Simulator` (iOS) or `emulator -avd <name>` (Android; `emulator -list-avds` lists names).
2. Install your app on it (drag the `.app` onto the Simulator, or `adb install app.apk`).
3. Set `APP_ID`, `MOBILE_TEST_USER` and `MOBILE_TEST_PASSWORD` in `.env`.
4. Run `maestro studio`, click elements to find their ids, and replace the placeholder ids (`email_input`, `login_button`, `home_screen`) in the flows.
5. Run `make test-mobile-smoke`, then `make test-mobile`.

**Make it yours.** Add a flow per screen in `regression/`. Ask developers for stable accessibility ids
(`accessibilityIdentifier` on iOS, `testTag` or resource id on Android). In CI, switch on the Android and iOS
nightly jobs (Part A, Step 5) with links to your latest staging builds.

**Manual checks no automation covers well:** a real budget Android phone (`scrcpy` mirrors it on your Mac),
a real iPhone, poor network (Network Link Conditioner on iOS, emulator network settings on Android),
interruptions (calls, notifications), and upgrading from the previous version with data kept.

**Watch out for.**
- **Keep only one simulator or emulator open.** With several open, Maestro may pick the wrong one.
- The sample flows **will fail** until you set a real `APP_ID` and real element ids. That's expected.
- iOS CI jobs need a **simulator** build (`.app`), not a device build (`.ipa`).

### Stage 8. Load and performance

**What it checks.** Whether the system stays fast and stable under traffic (k6), and whether web pages load fast (Lighthouse).

**Where it lives.** `performance/k6/tasks-api.js` and `performance/lighthouse/lighthouserc.json`.

**Run it.**

| Command | What it does | Duration |
| --- | --- | --- |
| `make test-load` | 1 virtual user: checks the script works | 30 seconds |
| `make test-load PROFILE=load` | Normal expected traffic (20 users) | 5 minutes |
| `make test-load PROFILE=stress` | Ramps to 200 users to find the breaking point | 6 minutes |
| `make test-load PROFILE=spike` | Sudden burst to 200 users, then back | 2.5 minutes |
| `make test-load PROFILE=soak` | 20 users for 30 minutes, to find leaks and slow decline | 30 minutes |
| `make test-perf-web` | Lighthouse: speed, accessibility and best-practice scores for `BASE_URL` | 1-2 minutes |

The load test starts and stops the sample API by itself, so it's safe to run anytime.

**Pass or fail rules** (the "performance budget", at the bottom of `options` in the k6 file): fewer than 1% errors,
95% of requests under 300 ms, 99% under 800 ms. Agree real numbers with your team.

**Make it yours.** Load-test a **staging** environment that matches production in size, never production itself
without a plan. On the device side, use Xcode Instruments and Android Studio Profiler for app start time, memory and dropped frames.

**Watch out for.**
- Load testing a system you don't own can look like an attack and may be illegal. Only test your own systems.
- Load numbers from a laptop are a rough guide; your Mac and network become the bottleneck at high user counts.

### Stage 9. App security and pen testing

Security testing happens at two points: Stage 1 checks the **code**; Stage 9 attacks the **running app**.

| Layer | Tool | How | When |
| --- | --- | --- | --- |
| API and web app | OWASP ZAP | `make security-app`: reads the OpenAPI spec and attacks every endpoint (injection, XSS, missing headers…) | Nightly |
| Mobile app file | MobSF | `make security-mobile`, then drag an `.apk` or `.ipa` into http://localhost:8000 | Before each release |
| Logic and access control | You | Work through `security/pen-test-checklist.md` | Before major releases |

**Where it lives.** `security/zap-rules.tsv` decides which ZAP findings fail the build. `security/pen-test-checklist.md` is the manual checklist.

**Run it.** Start the container runtime once (`colima start`), then `make security-app`. Open `reports/zap/zap-report.html`.

**Make it yours.** Scan your staging API with `bash scripts/zap-api-scan.sh https://staging-api.yourapp.com`
(it needs an `/openapi.yaml` there; ask your backend team to publish one). Add more rules as FAIL once you've fixed the existing warnings.

**Watch out for.**
- Only scan systems you own or have **written permission** to test. ZAP sends real attack traffic.
- Scanners miss business-logic flaws, like one user reading another user's data by changing an id. That's what the manual checklist is for, and it's where the serious bugs usually are.
- If ZAP can't reach the sample API on your Mac, the nightly CI job still runs the scan on Linux; check its report there.

### Stage 10. AI: AI-assisted testing and testing AI features

This stage has two halves.

**A. AI helps you test** (works with Claude Code, OpenAI Codex, Cursor and others)

| File | Purpose |
| --- | --- |
| `AGENTS.md` | Rules every AI agent follows in this repo: structure, selectors, tagging, no fixed waits, no secrets |
| `CLAUDE.md` | Points Claude Code to `AGENTS.md` |
| `.mcp.json` | Gives Claude Code a real browser (Playwright MCP) to explore your app |
| `ai/prompts/` | Ready prompts: review a requirement, write tests, explore the app, triage a failure, write a bug report, draft the release report |

How to use it: open your AI tool in the repo folder and paste a prompt from `ai/prompts/`. For Codex and other tools,
add the Playwright MCP server using that tool's own MCP settings (the command is `npx @playwright/mcp@0.0.88`).

**Always review what the AI produces and run it yourself.** It can write tests that pass for the wrong reason or misread a requirement.

**B. Testing your product's AI features** (only if your product uses an AI model)

**What it checks.** That the AI answers correctly, stays on topic, resists prompt injection, doesn't leak private
data and doesn't invent features. It's like any other test, with assertions on the AI's answers.

**Where it lives.** `ai/evals/promptfooconfig.yaml` (the tests) and `ai/evals/prompts/support-assistant.txt` (a sample assistant prompt).

**Run it.** Add `ANTHROPIC_API_KEY` (or `OPENAI_API_KEY`, and switch the provider in the config) to `.env`, then
`make test-ai-evals`. Open `reports/ai-evals.html`.

**Make it yours.** Replace the sample prompt with your feature's real prompt, and add a test for every bad answer users report.

**Watch out for.**
- Each run costs a little in API usage, which is why the nightly job is off until you switch it on.
- AI answers vary between runs. Judge trends over several runs, not one failure; "llm-rubric" checks are graded by another model and can be wrong too.

---

## Part C. How the automation fits together

| Piece | File | What it automates |
| --- | --- | --- |
| One command per step | `Makefile` | Every stage, plus setup and helpers. `make help` lists them in order |
| Install | `setup/install-mac.sh`, `setup/Brewfile` | The whole Mac toolchain, safe to re-run |
| Install check | `setup/verify.sh` | Confirms every tool; tells you how to fix what's missing |
| Install check in CI | `.github/workflows/setup-check.yml` | Runs the install on a clean Mac monthly and whenever setup files change, so a broken install is caught before a new teammate hits it |
| The pipeline | `.github/workflows/pipeline.yml` | Stages 1 to 6 on every PR and merge, each stage waiting for the one before |
| Screenshot approval | `.github/workflows/update-visual-baselines.yml` | Creates or refreshes the approved CI screenshots on a review branch |
| Nightly | `.github/workflows/nightly.yml` | Stages 5 (all browsers + visual), 7, 8, 9 and 10 at 03:00 Nairobi time, weekdays |
| Shared CI setup | `.github/actions/setup/action.yml` | Same Go, Node and Python versions in every job |
| Updates | `.github/dependabot.yml` | Weekly pull requests to update tools and libraries, tested by the pipeline |
| Bug reports | `.github/ISSUE_TEMPLATE/bug_report.yml` | A form that makes every bug report complete |
| PR checklist | `.github/pull_request_template.md` | Reminds authors to test at the right level and review AI output |

**Reports.** Every suite writes its own files, so running one never erases another:

| What | Where |
| --- | --- |
| JUnit results (every suite) | `reports/junit/<suite>.xml`, for example `go-unit.xml`, `playwright-web-pr.xml` |
| Playwright HTML report | `reports/playwright/<suite>/` (open with `make report SUITE=<suite>`) |
| Traces, screenshots, videos | `reports/playwright-artifacts/<suite>/` |
| Security scan output | `reports/security/`, `reports/zap/` |

**Five outcomes, not two.** Every suite ends with a table of **passed**, **flaky**, **failed**, **blocked** and
**skipped** tests (`make results` shows all of them):

- **flaky**: the test failed, then passed on a retry. It doesn't fail the run, but find the cause.
- **failed**: the test ran and an assertion was wrong. Look at the product or the test.
- **blocked**: the test never reached its assertion: a setup error, a missing or mismatched browser, a service that
  was down, or a suite with no report at all. Fix the environment and rerun. Blocked always fails the run.
- **skipped**: deliberately not run.

In CI, every job uploads `reports/` as an artifact (**Actions** tab → the run → **Artifacts**), and each job's table
appears on the run's **Summary** page.

**Local equals CI.** Every workflow step that tests something calls a `make` target, so each check is defined once.
`make test-pr` runs the same targets as the Pipeline on a pull request, and `make test-nightly` the same as Nightly
(mobile and AI evals run there only when switched on). `make check-tooling` compares them and fails on any difference.

**Run any workflow by hand.** *Actions → choose the workflow → Run workflow.* Nightly lets you pick the load profile.

---

## Part D. Routines

| When | Do |
| --- | --- |
| Every morning | Check the Nightly run. Triage each failure: product bug, test bug, flaky test or environment (prompt: `ai/prompts/triage-failure.md`) |
| New story | Review it with `docs/checklists/requirement-review.md`; review designs with `docs/checklists/figma-review.md` |
| While a feature is built | Write tests at the lowest stage that can catch the problem: unit before backend before API before UI |
| Every pull request | `make test-pr` locally; the Pipeline must pass before merge |
| Weekly | Merge Dependabot updates; fix or delete quarantined flaky tests |
| Monthly | Update the versions in `scripts/tool-versions.env` and `.mcp.json`, in one pull request |
| Before release | `docs/checklists/release-checklist.md`, an exploratory session (`docs/checklists/exploratory-session.md`), manual security checks, then `docs/templates/release-report.md` |
| After a bug escapes | Add a test at the stage that should have caught it |

---

## Part E. Troubleshooting and known limits

### Common problems

| Symptom | Likely cause | Fix |
| --- | --- | --- |
| `command not found` right after setup | Terminal opened before setup changed PATH | Open a new Terminal window |
| `make setup` stops at Xcode | Xcode not installed or never opened | Install from the App Store, open once, run `make setup` again |
| `brew bundle` fails on one item | Homebrew renamed or removed a package | Run `brew update`, then `make setup`; check the Setup check workflow's latest run |
| `make report` asks for a suite | Each suite keeps its own report | `make report SUITE=web-pr` (it lists the suites you have) |
| A suite shows **blocked** with "browsers … not installed" | The browsers don't match the pinned Playwright version | `make browsers`, then rerun |
| `security-code` stops with "MISSING: …" | A scanner isn't installed | Install it as the message says; a missing scanner is never a pass |
| Port 8080 already in use | A sample API is still running | `make service-stop` |
| Web tests time out | No internet, or the target site is down | Open `BASE_URL` in a browser; rerun |
| Visual test fails on first run | No approved screenshots yet (the first run creates them and reports a failure) | Locally: run it again, then commit the new images. In CI: run the *Update visual baselines* workflow and merge its pull request |
| Visual test fails after a design change | The approved screenshots are out of date | Check the difference in the report; if the change is intended, run *Update visual baselines* (CI) or `make test-visual-update` (Mac) |
| Maestro: "no devices" or wrong device | No device, or more than one, is open | Open exactly one simulator or emulator |
| Maestro can't find an element | Placeholder ids not replaced | Use `maestro studio` to get real ids |
| ZAP: "No container runtime running" | Colima not started | `colima start` |
| Lighthouse: Chrome not found | Playwright browsers not installed | `npx playwright install chromium` |
| AI evals: authentication error | Missing or wrong API key | Check `.env` (locally) or repo secrets (CI) |
| Pipeline stage shows "skipped" | An earlier stage failed | Fix the first failed stage; later ones then run |
| Nightly didn't run at 03:00 | GitHub starts scheduled runs late (sometimes by an hour) when it's busy | Wait, or run it manually from the Actions tab |

### Known limits (what this pack does not do)

- **The samples are samples.** The Tasks API and the practice shop show the patterns; real value comes once you point each stage at your product (Part A, Step 5).
- **Real devices.** Simulators and emulators don't catch everything (performance on low-end phones, cameras, push notifications on some setups). Keep a real-device check in every release; a paid device cloud is the usual next step when you need more.
- **iOS in CI needs macOS runners**, which use free minutes fast on private repos.
- **Security scans aren't a full pen test.** For high-risk products (payments, health data), plan a professional penetration test.
- **Contract testing between services** (for example with [Pact](https://pact.io/), open source) isn't included; add it when several teams change APIs independently.
- **Test data and environments** (seeding, resetting staging) depend on your systems and need to be designed with your developers.
