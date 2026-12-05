# Test strategy

One page that says what you test, how and when. Stage numbers match docs/walkthrough.md.

Fill in the bracketed parts for your product. Keep this page short and current; it's the first thing a new
team member or tester should read.

## Product and scope
- **Product:** [name, one-line description]
- **Platforms:** [Web / iOS / Android]
- **In scope:** [features, integrations]
- **Out of scope:** [what we deliberately don't test, and why]

## Quality goals
- No critical or high bugs escape to production.
- Every critical user journey has an automated test.
- Pull request feedback in under 10 minutes.
- WCAG 2.1 AA for all new screens.
- [Performance target, e.g. 95% of API responses under 500 ms]

## Critical user journeys
| # | Journey | Platforms | Automated? |
| --- | --- | --- | --- |
| 1 | [Sign up and log in] | Web, iOS, Android | [Yes / Planned] |
| 2 | [Core action of the product] | | |
| 3 | [Payment or subscription] | | |
| 4 | [Settings and profile] | | |
| 5 | [Logout and session expiry] | | |

## Test levels and ownership
| Level | Tool | Owner | Runs |
| --- | --- | --- | --- |
| Code checks and code security | gofmt, go vet, tsc, Gitleaks, Semgrep, Trivy, govulncheck | Developers + QA | Every PR |
| Unit | go test, Vitest, pytest [+ XCTest / JUnit for native apps] | Developers | Every PR |
| Backend | httptest, Supertest, FastAPI TestClient | Developers + QA | Every PR |
| API | Playwright API testing | QA + backend | Every PR |
| End-to-end | Playwright | QA | Every PR |
| Web UI | Playwright | QA | PR (smoke), merge (full) |
| Mobile UI | Maestro | QA | Nightly |
| Accessibility | axe, VoiceOver, TalkBack | QA + design | PR (auto), release (manual) |
| Visual | Playwright screenshots | QA | Merge, nightly |
| Performance | Lighthouse, k6, Instruments, Profiler | QA | Nightly, before release |
| App security | OWASP ZAP, MobSF, pen test checklist | QA + engineering | Nightly (ZAP), before release |
| AI features | promptfoo evals | QA | Nightly (only if the product uses AI) |
| Exploratory | Session-based | QA | Every release |

## Device and browser matrix
| Platform | Covered |
| --- | --- |
| Web | Chrome, Firefox, Safari (WebKit), mobile Safari and Chrome viewports |
| iOS | Oldest supported iOS, latest iOS; small iPhone, Pro Max, iPad; one real iPhone |
| Android | Oldest supported Android, latest; small, large, tablet; one real budget phone |

## Environments and test data
- **Environments:** [dev, staging, production] and which tests run where.
- **Test accounts:** stored as GitHub secrets; never personal accounts.
- **Data:** tests create their own data through the API and clean up after themselves.

## Entry and exit criteria for a release
**Ready to test:** stories have acceptance criteria, build deployed to staging, smoke suite green.
**Ready to release:** regression green, no open critical or high bugs, exploratory sessions done,
release report signed off.

## Defect severity
| Severity | Meaning | Example |
| --- | --- | --- |
| Critical | Blocks a core journey or loses data or money; no workaround | Payments fail |
| High | Core feature broken; workaround is painful | Can't edit profile |
| Medium | Feature partly broken; easy workaround | Filter resets on refresh |
| Low | Cosmetic or minor | Misaligned icon |
