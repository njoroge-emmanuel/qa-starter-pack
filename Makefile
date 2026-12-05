# QA Starter Pack - one command for every step.
# Run `make` or `make help` to see the list. Stages run fastest-first, in pipeline order.
# Works with the make that ships with macOS.

SHELL := /bin/bash

GO_DIR   := services/go-tasks
PY_DIR   := services/python-tasks
PYTEST   := ../../.venv/bin/pytest
PROFILE  ?= smoke

.DEFAULT_GOAL := help
.PHONY: help setup verify install lint security-code test-unit test-backend test-api test-web test-web-smoke \
        test-a11y test-visual test-visual-update test-e2e test-mobile test-mobile-smoke test-load test-perf-web \
        security-app security-mobile test-ai-evals test-pr test-nightly test-all report service-start service-stop clean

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
	@python3 -m venv .venv && .venv/bin/pip install --quiet -r $(PY_DIR)/requirements.txt
	@cd $(GO_DIR) && go mod download

# ---------------------------------------------------------------- Stage 1: code quality and code security
lint: ## [1] Check formatting and types (Go, TypeScript, Python)
	@test -z "$$(gofmt -l $(GO_DIR))" || (echo "Go files need formatting: gofmt -w $(GO_DIR)"; gofmt -l $(GO_DIR); exit 1)
	@cd $(GO_DIR) && go vet ./...
	@npx tsc --noEmit
	@.venv/bin/python -m compileall -q $(PY_DIR)/app $(PY_DIR)/tests
	@echo "Lint passed."

security-code: ## [1] Scan code: secrets (Gitleaks), risky code (Semgrep), vulnerable packages (Trivy, govulncheck)
	@mkdir -p reports
	@echo "--- Gitleaks: secrets in Git history"
	@gitleaks git --redact --no-banner --report-path reports/gitleaks.json .
	@echo "--- Semgrep: risky code patterns"
	@semgrep scan --config p/default --error --quiet --exclude node_modules --exclude .venv
	@echo "--- Trivy: vulnerable dependencies (HIGH and CRITICAL fail)"
	@trivy fs --scanners vuln --severity HIGH,CRITICAL --exit-code 1 --skip-dirs node_modules --skip-dirs .venv --quiet .
	@echo "--- govulncheck: Go vulnerabilities that your code actually calls"
	@cd $(GO_DIR) && (command -v govulncheck >/dev/null && govulncheck ./... || echo "govulncheck not installed - skipped (make setup installs it)")

# ---------------------------------------------------------------- Stage 2: unit tests
test-unit: ## [2] Unit tests in Go, TypeScript and Python
	@mkdir -p reports
	@echo "--- Go"
	@cd $(GO_DIR) && go test -race -count=1 -run 'TestValidate|TestStore' ./...
	@echo "--- TypeScript"
	@npx vitest run services/node-tasks/tests/validate.test.ts
	@echo "--- Python"
	@cd $(PY_DIR) && $(PYTEST) -m unit

# ---------------------------------------------------------------- Stage 3: backend tests
test-backend: ## [3] Backend tests: real handlers, in memory (Go, TypeScript, Python)
	@mkdir -p reports
	@echo "--- Go"
	@cd $(GO_DIR) && go test -race -count=1 -cover -run 'TestServer' ./...
	@echo "--- TypeScript"
	@npx vitest run services/node-tasks/tests/app.test.ts
	@echo "--- Python"
	@cd $(PY_DIR) && $(PYTEST) -m backend

# ---------------------------------------------------------------- Stage 4: API tests
test-api: ## [4] API tests over HTTP (starts the sample Go API automatically)
	@npx playwright test --project=api

# ---------------------------------------------------------------- Stage 5: web tests
test-web: ## [5] Web tests in 5 browser profiles (screenshots run separately: make test-visual)
	@npx playwright test --project=web-chromium --project=web-firefox --project=web-webkit --project=web-mobile-safari --project=web-mobile-chrome --grep-invert @visual

test-web-smoke: ## [5] Web smoke tests in Chromium only (fast)
	@npx playwright test --project=web-chromium --grep @smoke

test-a11y: ## [5] Accessibility scan (axe, WCAG 2.1 AA)
	@npx playwright test --project=web-chromium --grep @a11y

test-visual: ## [5] Visual regression against approved screenshots
	@npx playwright test --project=web-chromium --grep @visual

test-visual-update: ## [5] Approve new screenshots after an intended design change
	@npx playwright test --project=web-chromium --grep @visual --update-snapshots

# ---------------------------------------------------------------- Stage 6: functional end-to-end tests
test-e2e: ## [6] End-to-end user journeys
	@npx playwright test --project=e2e

# ---------------------------------------------------------------- Stage 7: mobile tests
test-mobile-smoke: ## [7] Mobile smoke flows on the open simulator/emulator (needs APP_ID)
	@bash scripts/run-maestro.sh maestro-smoke --include-tags=smoke

test-mobile: ## [7] All mobile flows on the open simulator/emulator
	@bash scripts/run-maestro.sh maestro-all

# ---------------------------------------------------------------- Stage 8: load and performance
test-load: ## [8] k6 load test on the sample API. PROFILE=smoke|load|stress|spike|soak
	@command -v k6 >/dev/null || (echo "k6 not installed: brew install k6"; exit 1)
	@bash scripts/with-service.sh k6 run -e PROFILE=$(PROFILE) -e API_BASE_URL=http://localhost:8080 \
	  --summary-export=reports/k6-$(PROFILE).json performance/k6/tasks-api.js

test-perf-web: ## [8] Lighthouse page speed and quality budgets for BASE_URL
	@. scripts/env.sh; \
	  export CHROME_PATH="$$(node -e "console.log(require('@playwright/test').chromium.executablePath())")"; \
	  npx --yes @lhci/cli autorun --config=performance/lighthouse/lighthouserc.json --collect.url="$${BASE_URL:-https://www.saucedemo.com}"

# ---------------------------------------------------------------- Stage 9: application security (pen testing)
security-app: ## [9] OWASP ZAP attack scan of the sample API (needs: colima start)
	@bash scripts/with-service.sh bash scripts/zap-api-scan.sh

security-mobile: ## [9] Start MobSF at http://localhost:8000 to scan an .apk/.ipa (needs: colima start)
	@echo "Open http://localhost:8000 and drag in your .apk or .ipa. Press Ctrl+C to stop."
	@docker run --rm -p 8000:8000 opensecurity/mobile-security-framework-mobsf:latest

# ---------------------------------------------------------------- Stage 10: AI
test-ai-evals: ## [10] Test an AI feature's answers with promptfoo (needs an API key in .env)
	@mkdir -p reports
	@. scripts/env.sh; \
	  test -n "$${ANTHROPIC_API_KEY}$${OPENAI_API_KEY}" || { echo "Add ANTHROPIC_API_KEY or OPENAI_API_KEY to .env first."; exit 1; }; \
	  npx --yes promptfoo@latest eval -c ai/evals/promptfooconfig.yaml -o reports/ai-evals.html --no-progress-bar

# ---------------------------------------------------------------- Bundles
test-pr: lint test-unit test-backend test-api test-web-smoke test-a11y test-e2e ## Everything a pull request runs (about 5 minutes)
	@echo "All pull request checks passed."

test-nightly: test-web test-visual test-perf-web ## Heavier checks (mobile, load and security run separately)
	@echo "Nightly web checks passed."

test-all: test-pr security-code test-web test-visual test-load ## Everything that runs on this Mac without a device or API key
	@echo "Full local run passed."

# ---------------------------------------------------------------- Helpers
report: ## Open the last Playwright HTML report
	@npx playwright show-report reports/playwright

service-start: ## Start the sample Go API on http://localhost:8080 (Ctrl+C to stop)
	@cd $(GO_DIR) && go run .

service-stop: ## Stop anything left running on port 8080
	@lsof -ti tcp:8080 | xargs kill 2>/dev/null || echo "Nothing running on 8080."

clean: ## Delete reports and build output
	@rm -rf reports test-results .bin
