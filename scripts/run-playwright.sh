#!/usr/bin/env bash
# Runs one Playwright suite with its own report files, then summarises it (passed, failed, blocked, skipped).
#
# Usage: bash scripts/run-playwright.sh <suite> "<title>" <browsers|-> -- <playwright test arguments>
#   <suite>     name used for the files: reports/playwright/<suite>/, reports/junit/playwright-<suite>.xml,
#               reports/playwright-artifacts/<suite>/ (traces, screenshots, videos)
#   <browsers>  comma-separated browsers the suite needs (chromium,firefox,webkit), or - for none (API tests)
#
# Exit code is non-zero if any test failed or was blocked, or if the suite could not run at all.
set -uo pipefail

suite="$1"; title="$2"; browsers="$3"; shift 3
[ "${1:-}" = "--" ] && shift

# Remove this suite's previous result first, so an old report can never stand in for a run that didn't happen.
rm -f "reports/junit/playwright-${suite}.xml"
mkdir -p reports/junit

status=0
if [ "$browsers" != "-" ]; then
  bash scripts/check-browsers.sh ${browsers//,/ } || status=1
fi
if [ "$status" -eq 0 ]; then
  PW_SUITE="$suite" npx --no-install playwright test "$@" || status=1
fi
"${PYTHON:-.venv/bin/python}" scripts/test_summary.py --title "$title" --expect "playwright-${suite}" || status=1
exit "$status"
