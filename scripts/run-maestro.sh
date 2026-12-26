#!/usr/bin/env bash
# Runs the Maestro flows (mobile/maestro) on the ONE simulator or emulator that is currently open,
# passing values from .env into the flows.
#
# Usage: bash scripts/run-maestro.sh <report-name> [extra maestro args]
#   bash scripts/run-maestro.sh maestro-smoke --include-tags=smoke
#   bash scripts/run-maestro.sh maestro-all
set -euo pipefail

NAME="${1:-maestro}"; shift || true

[ -f .env ] || { echo "No .env file. Run: cp .env.example .env" >&2; exit 1; }
. scripts/env.sh

if [ -z "${APP_ID:-}" ] || [ "$APP_ID" = "com.example.app" ]; then
  echo "Set APP_ID in .env to your app's bundle id (iOS) or package name (Android)." >&2
  exit 1
fi

# The report goes to reports/junit/ like every other suite, so `make results` includes mobile.
mkdir -p reports/junit
maestro test mobile/maestro \
  -e APP_ID="$APP_ID" \
  -e TEST_USER="${MOBILE_TEST_USER:-}" \
  -e TEST_PASSWORD="${MOBILE_TEST_PASSWORD:-}" \
  --format junit \
  --output "reports/junit/${NAME}.xml" \
  "$@"
