#!/usr/bin/env bash
# Checks that every tool the pipeline needs is installed and working.
# Run from the repo root:  make verify   (or: bash setup/verify.sh)
# Exit code is 0 only when nothing REQUIRED is missing.

REQUIRED_MISSING=0; OPTIONAL_MISSING=0; PASS=0

ok()  { printf "  \033[0;32m✓\033[0m %-24s %s\n" "$1" "$2"; PASS=$((PASS+1)); }
bad() { printf "  \033[0;31m✗\033[0m %-24s %s\n" "$1" "$2"; REQUIRED_MISSING=$((REQUIRED_MISSING+1)); }
opt() { printf "  \033[0;33m○\033[0m %-24s %s\n" "$1" "$2"; OPTIONAL_MISSING=$((OPTIONAL_MISSING+1)); }

# check <name> <command> <required|optional> <hint>
check() {
  local out
  out=$(eval "$2" 2>/dev/null | head -n1)
  if [ -n "$out" ]; then ok "$1" "$out"
  elif [ "$3" = "required" ]; then bad "$1" "missing - $4"
  else opt "$1" "not ready (optional) - $4"
  fi
}

echo ""
echo "Stage 0 - Core"
check "Git"              "git --version"                          required "make setup"
check "GitHub CLI"       "gh --version"                           required "make setup"
check "Go"               "go version"                             required "make setup"
check "Node.js"          "node --version"                         required "make setup"
check "Python"           "python3 --version"                      required "make setup"
check ".env file"        "[ -f .env ] && echo present"            required "cp .env.example .env"
check "Node packages"    "[ -d node_modules/@playwright/test ] && echo installed" required "npm install"
check "Python packages"  "[ -x .venv/bin/pytest ] && echo installed" required "make setup"

echo ""
echo "Stages 1-6 - Code, unit, backend, API, web, end-to-end"
check "Playwright"       "npx --no-install playwright --version"  required "npm install"
check "Browsers match"   "bash scripts/check-browsers.sh chromium firefox webkit 2>/dev/null && echo 'match the pinned Playwright'" required "make browsers"
check "Gitleaks"         "gitleaks version"                       required "brew install gitleaks"
check "Semgrep"          "semgrep --version"                      required "brew install semgrep"
check "Trivy"            "trivy --version"                        required "brew install trivy"
check "govulncheck"      "govulncheck -version | grep -i 'scanner\|govulncheck'" optional "go install golang.org/x/vuln/cmd/govulncheck@latest"

echo ""
echo "Stage 7 - Mobile"
check "Xcode"            "xcodebuild -version"                    optional "install Xcode from the App Store (iOS testing)"
check "iOS simulators"   "xcrun simctl list devices available | grep -c iPhone | grep -v '^0$' | sed 's/$/ iPhone simulators/'" optional "Xcode > Settings > Components"
check "Java 17"          "java -version 2>&1 | grep -i version"   optional "brew install --cask temurin@17 (needed by Maestro)"
check "adb"              "adb version"                            optional "brew install --cask android-platform-tools"
check "Android emulator" "emulator -version 2>&1 | grep -i 'emulator version'" optional "open Android Studio once"
check "Android devices"  "emulator -list-avds | grep -c . | grep -v '^0$' | sed 's/$/ virtual devices/'" optional "Android Studio > Virtual Device Manager"
check "Maestro"          "maestro --version"                      optional "brew install mobile-dev-inc/tap/maestro"
check "scrcpy"           "scrcpy --version"                       optional "brew install scrcpy"

echo ""
echo "Stages 8-10 - Load, app security, AI"
check "k6"               "k6 version"                             optional "brew install k6"
check "Docker CLI"       "docker --version"                       optional "brew install docker colima"
check "Container runtime" "docker info --format '{{.ServerVersion}}' 2>/dev/null | sed 's/^/running, engine /'" optional "colima start"
check "AI eval API key"  "grep -Eq '^(ANTHROPIC|OPENAI)_API_KEY=.+' .env && echo set" optional "only needed if you test an AI feature"

echo ""
printf "Result: %d ready, %d required missing, %d optional not ready\n\n" "$PASS" "$REQUIRED_MISSING" "$OPTIONAL_MISSING"
if [ "$REQUIRED_MISSING" -eq 0 ]; then
  echo "Core pipeline ready. Next: make test-pr"
  [ "$OPTIONAL_MISSING" -gt 0 ] && echo "Items marked ○ are only needed for the stages named above them."
  exit 0
else
  echo "Fix the ✗ items (the hint says how), then run: make verify"
  exit 1
fi
