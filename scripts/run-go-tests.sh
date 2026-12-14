#!/usr/bin/env bash
# Runs the Go tests matching a pattern and writes a JUnit report like every other suite.
#
# Usage: bash scripts/run-go-tests.sh <suite> '<test name regex>' [extra go test flags]
#   writes reports/raw/<suite>.json (raw go test output) and reports/junit/<suite>.xml
set -uo pipefail

suite="$1"; pattern="$2"; shift 2
root="$(pwd)"
mkdir -p reports/raw reports/junit
rm -f "reports/junit/${suite}.xml"

(cd services/go-tasks && go test -json -race -count=1 "$@" -run "$pattern" ./... > "${root}/reports/raw/${suite}.json")
go_status=$?
python3 scripts/go_test_junit.py "reports/raw/${suite}.json" "reports/junit/${suite}.xml" "$suite" || exit 1
# Coverage and build errors are only in the raw output: show them.
grep -h '"Output"' "reports/raw/${suite}.json" | grep -Eo '"Output":"(coverage: [^"]*|# [^"]*|[^"]*cannot[^"]*|[^"]*undefined[^"]*)' \
  | sed 's/"Output":"/  /; s/\\n$//' | sort -u
exit "$go_status"
