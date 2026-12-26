#!/usr/bin/env bash
# OWASP ZAP API scan (Stage 9). Reads the API's OpenAPI spec, then attacks every endpoint with
# common exploits (injection, XSS, header checks...). Runs ZAP in a container.
#
# Usage: bash scripts/zap-api-scan.sh [base-url]
#   Default base URL: the local sample API on port 8080 (start it with scripts/with-service.sh).
# ONLY scan systems you own or have written permission to test.
set -euo pipefail

. scripts/tool-versions.env

TARGET="${1:-http://host.docker.internal:8080}"
SPEC_URL="${TARGET%/}/openapi.yaml"

command -v docker >/dev/null || { echo "Docker CLI not found. Run: brew install docker colima && colima start" >&2; exit 1; }
docker info >/dev/null 2>&1 || { echo "No container runtime running. Run: colima start" >&2; exit 1; }

mkdir -p reports/zap
cp security/zap-rules.tsv reports/zap/
chmod 777 reports/zap   # the ZAP container runs as its own user and must write the report here

echo "Scanning ${SPEC_URL} ..."
docker run --rm \
  --add-host=host.docker.internal:host-gateway \
  -v "$(pwd)/reports/zap:/zap/wrk:rw" \
  "ghcr.io/zaproxy/zaproxy:$PINNED_ZAP" \
  zap-api-scan.py -t "$SPEC_URL" -f openapi -c zap-rules.tsv -r zap-report.html -J zap-report.json -I

echo "Report: reports/zap/zap-report.html"
