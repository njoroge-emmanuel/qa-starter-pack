# QA Starter Pack - one command for every step.
# Run `make` or `make help` to see the list. Stages run fastest-first, in pipeline order.
# Works with the make that ships with macOS.

SHELL := /bin/bash

# The version of each tool that npm, pip and Go don't pin.
include scripts/tool-versions.env

GO_DIR   := services/go-tasks
PY_DIR   := services/python-tasks
PYTEST   := ../../.venv/bin/pytest
PROFILE  ?= smoke
PLAYWRIGHT := npx --no-install playwright
BROWSERS ?= chromium firefox webkit
PW_RUN   := bash scripts/run-playwright.sh
PYTHON   := .venv/bin/python

.DEFAULT_GOAL := help
.PHONY: help setup verify install browsers lint check-tooling security-code test-unit test-backend test-api test-web test-web-pr test-web-smoke \
        test-a11y test-visual test-visual-update test-e2e test-mobile test-mobile-smoke test-load test-perf-web \
        security-app security-mobile test-ai-evals test-pr test-nightly test-all results report service-start service-stop clean

help: ## Show every command
	@printf "\nQA Starter Pack - run these in order the first time:\n\n"
	@grep -E '^[a-zA-Z0-9_-]+:.*## ' Makefile | awk 'BEGIN {FS = ":.*## "}; {printf "  \033[36mmake %-20s\033[0m %s\n", $$1, $$2}'
	@printf "\nFull guide: docs/walkthrough.md\n\n"

# ---------------------------------------------------------------- Stage 0: setup
setup: ## [0] Install every tool on this Mac (one time, safe to re-run)
	@bash setup/install-mac.sh

verify: ## [0] Check every tool is installed and working
	@bash setup/verify.sh

install: ## [0] Install project packages only (Node, Python, Go) - used by CI
	@npm ci
	@python3 -m venv .venv && .venv/bin/pip install --quiet -r $(PY_DIR)/requirements.txt -r scripts/requirements.txt
	@cd $(GO_DIR) && go mod download

browsers: ## [0] Install the Playwright browsers that match this repo's pinned Playwright version
	@$(PLAYWRIGHT) install $(WITH_DEPS) $(BROWSERS)

# ---------------------------------------------------------------- Stage 1: code quality and code security
lint: ## [1] Check formatting and types (Go, TypeScript, Python)
	@test -z "$$(gofmt -l $(GO_DIR))" || (echo "Go files need formatting: gofmt -w $(GO_DIR)"; gofmt -l $(GO_DIR); exit 1)
	@cd $(GO_DIR) && go vet ./...
	@npx --no-install tsc --noEmit
	@.venv/bin/python -m compileall -q $(PY_DIR)/app $(PY_DIR)/tests scripts
	@echo "Lint passed."

check-tooling: ## [1] Test the pipeline's own scripts, and check local commands match the CI workflows
	@.venv/bin/python -m pytest -q -p no:cacheprovider scripts/tests
	@.venv/bin/python scripts/check_parity.py

security-code: ## [1] Scan code: secrets (Gitleaks), risky code (Semgrep), vulnerable packages (Trivy, govulncheck)
	@bash scripts/require-tools.sh gitleaks semgrep trivy govulncheck
	@mkdir -p reports/security; status=0; \
	  echo "--- Gitleaks: secrets in Git history"; \
	  gitleaks git --redact --no-banner --report-path reports/security/gitleaks.json . || status=1; \
	  echo "--- Semgrep: risky code patterns"; \
	  semgrep scan --config p/default --error --quiet --exclude node_modules --exclude .venv || status=1; \
	  echo "--- Trivy: vulnerable dependencies (HIGH and CRITICAL fail)"; \
	  trivy fs --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --skip-dirs node_modules --skip-dirs .venv --quiet . || status=1; \
	  echo "--- govulncheck: Go vulnerabilities that your code actually calls"; \
	  (cd $(GO_DIR) && govulncheck ./...) || status=1; \
	  if [ $$status -ne 0 ]; then echo "Code security: FINDINGS or SCAN ERRORS above. This is not a pass."; fi; \
	  exit $$status

# ---------------------------------------------------------------- Stage 2: unit tests
# Every suite runs even if an earlier one fails, so the reports are always complete; the target fails at the end.
test-unit: ## [2] Unit tests in Go, TypeScript and Python
	@rm -f reports/junit/go-unit.xml reports/junit/node-unit.xml reports/junit/python-unit.xml; status=0; \
	  echo "--- Go"; bash scripts/run-go-tests.sh go-unit 'TestValidate|TestStore' || status=1; \
	  echo "--- TypeScript"; npx --no-install vitest run services/node-tasks/tests/validate.test.ts --outputFile.junit=reports/junit/node-unit.xml || status=1; \
	  echo "--- Python"; (cd $(PY_DIR) && $(PYTEST) -m unit --junitxml=../../reports/junit/python-unit.xml) || status=1; \
	  $(PYTHON) scripts/test_summary.py --title "Unit tests" --expect go-unit node-unit python-unit || status=1; \
	  exit $$status

# ---------------------------------------------------------------- Stage 3: backend tests
test-backend: ## [3] Backend tests: real handlers, in memory (Go, TypeScript, Python)
	@rm -f reports/junit/go-backend.xml reports/junit/node-backend.xml reports/junit/python-backend.xml; status=0; \
	  echo "--- Go"; bash scripts/run-go-tests.sh go-backend 'TestServer' -cover || status=1; \
	  echo "--- TypeScript"; npx --no-install vitest run services/node-tasks/tests/app.test.ts --outputFile.junit=reports/junit/node-backend.xml || status=1; \
	  echo "--- Python"; (cd $(PY_DIR) && $(PYTEST) -m backend --junitxml=../../reports/junit/python-backend.xml) || status=1; \
	  $(PYTHON) scripts/test_summary.py --title "Backend tests" --expect go-backend node-backend python-backend || status=1; \
	  exit $$status

# ---------------------------------------------------------------- Stage 4: API tests
# Each Playwright suite has its own report: reports/playwright/<suite>/ and reports/junit/playwright-<suite>.xml.
test-api: ## [4] API tests over HTTP (starts the sample Go API automatically)
	@$(PW_RUN) api "API tests" - -- --project=api

# ---------------------------------------------------------------- Stage 5: web tests
test-web-pr: ## [5] What a pull request runs: smoke + accessibility, Chromium, in ONE run (one report)
	@$(PW_RUN) web-pr "Web smoke + accessibility" chromium -- --project=web-chromium --grep "@smoke|@a11y"

test-web: ## [5] Web tests in 5 browser profiles (screenshots run separately: make test-visual)
	@$(PW_RUN) web "Web, all browsers" chromium,firefox,webkit -- --project=web-chromium --project=web-firefox \
	  --project=web-webkit --project=web-mobile-safari --project=web-mobile-chrome --grep-invert @visual

test-web-smoke: ## [5] Web smoke tests only, Chromium (quick local check)
	@$(PW_RUN) web-smoke "Web smoke" chromium -- --project=web-chromium --grep @smoke

test-a11y: ## [5] Accessibility scan only (axe, WCAG 2.1 AA)
	@$(PW_RUN) a11y "Accessibility" chromium -- --project=web-chromium --grep @a11y

test-visual: ## [5] Visual regression against approved screenshots
	@$(PW_RUN) visual "Visual regression" chromium -- --project=web-chromium --grep @visual

test-visual-update: ## [5] Approve new screenshots after an intended design change
	@$(PW_RUN) visual-update "Visual baselines update" chromium -- --project=web-chromium --grep @visual --update-snapshots

# ---------------------------------------------------------------- Stage 6: functional end-to-end tests
test-e2e: ## [6] End-to-end user journeys
	@$(PW_RUN) e2e "End-to-end tests" chromium -- --project=e2e

# ---------------------------------------------------------------- Stage 7: mobile tests
test-mobile-smoke: ## [7] Mobile smoke flows on the open simulator/emulator (needs APP_ID)
	@bash scripts/run-maestro.sh maestro-smoke --include-tags=smoke

test-mobile: ## [7] All mobile flows on the open simulator/emulator
	@bash scripts/run-maestro.sh maestro-all

# ---------------------------------------------------------------- Stage 8: load and performance
test-load: ## [8] k6 load test on the sample API. PROFILE=smoke|load|stress|spike|soak
	@bash scripts/require-tools.sh k6
	@bash scripts/with-service.sh k6 run -e PROFILE=$(PROFILE) -e API_BASE_URL=http://localhost:8080 \
	  --summary-export=reports/k6-$(PROFILE).json performance/k6/tasks-api.js

test-perf-web: ## [8] Lighthouse page speed and quality budgets for BASE_URL
	@. scripts/env.sh; \
	  export CHROME_PATH="$$(node -e "console.log(require('@playwright/test').chromium.executablePath())")"; \
	  npx --yes @lhci/cli@$(PINNED_LHCI) autorun --config=performance/lighthouse/lighthouserc.json --collect.url="$${BASE_URL:-https://www.saucedemo.com}"

# ---------------------------------------------------------------- Stage 9: application security (pen testing)
security-app: ## [9] OWASP ZAP attack scan of the sample API (needs: colima start)
	@bash scripts/require-tools.sh docker
	@bash scripts/with-service.sh bash scripts/zap-api-scan.sh

security-mobile: ## [9] Start MobSF at http://localhost:8000 to scan an .apk/.ipa (needs: colima start)
	@echo "Open http://localhost:8000 and drag in your .apk or .ipa. Press Ctrl+C to stop."
	@docker run --rm -p 8000:8000 opensecurity/mobile-security-framework-mobsf:v$(PINNED_MOBSF)

# ---------------------------------------------------------------- Stage 10: AI
test-ai-evals: ## [10] Test an AI feature's answers with promptfoo (needs an API key in .env)
	@mkdir -p reports
	@. scripts/env.sh; \
	  test -n "$${ANTHROPIC_API_KEY}$${OPENAI_API_KEY}" || { echo "Add ANTHROPIC_API_KEY or OPENAI_API_KEY to .env first."; exit 1; }; \
	  npx --yes promptfoo@$(PINNED_PROMPTFOO) eval -c ai/evals/promptfooconfig.yaml -o reports/ai-evals.html --no-progress-bar

# ---------------------------------------------------------------- Bundles
# These match the GitHub workflows exactly. `make check-tooling` fails if they drift apart.
test-pr: lint check-tooling security-code test-unit test-backend test-api test-web-pr test-e2e ## Exactly what the Pipeline runs on a pull request
	@echo "All pull request checks passed."

test-nightly: PROFILE = load
test-nightly: test-web test-visual test-load test-perf-web security-app ## Exactly what Nightly always runs (mobile and AI run when switched on)
	@echo "All nightly checks passed."

test-all: test-pr test-nightly ## Everything that runs on this Mac without a device or API key
	@echo "Full local run passed."

results: ## Summarise every report in reports/junit: passed, flaky, failed, blocked, skipped
	@$(PYTHON) scripts/test_summary.py --title "All results"

# ---------------------------------------------------------------- Helpers
report: ## Open a Playwright HTML report: make report SUITE=web-pr (suites: api web-pr web e2e visual ...)
	@if [ -z "$(SUITE)" ]; then echo "Pick one: make report SUITE=<name>. Available:"; ls reports/playwright 2>/dev/null || echo "  (none yet)"; exit 1; fi
	@$(PLAYWRIGHT) show-report reports/playwright/$(SUITE)

service-start: ## Start the sample Go API on http://localhost:8080 (Ctrl+C to stop)
	@cd $(GO_DIR) && go run .

service-stop: ## Stop anything left running on port 8080
	@lsof -ti tcp:8080 | xargs kill 2>/dev/null || echo "Nothing running on 8080."

clean: ## Delete reports and build output
	@rm -rf reports test-results .bin
