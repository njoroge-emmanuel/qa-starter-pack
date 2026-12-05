#!/usr/bin/env bash
# Builds and starts the sample Go API, waits until it's healthy, runs a command, then stops the API.
# Used by load tests and security scans so they always have a safe, local target.
#
# Usage: bash scripts/with-service.sh <command...>
set -euo pipefail

PORT="${PORT:-8080}"
mkdir -p .bin reports
(cd services/go-tasks && go build -o ../../.bin/tasks-api .)

if curl -fsS "http://localhost:${PORT}/health" >/dev/null 2>&1; then
  echo "Something is already running on port ${PORT}. Stop it first (make service-stop), or set PORT." >&2
  exit 1
fi

PORT="$PORT" ./.bin/tasks-api > reports/tasks-api.log 2>&1 &
PID=$!
trap 'kill $PID 2>/dev/null || true' EXIT

for _ in $(seq 1 30); do
  curl -fsS "http://localhost:${PORT}/health" >/dev/null 2>&1 && break
  sleep 1
done
curl -fsS "http://localhost:${PORT}/health" >/dev/null || { echo "Sample API didn't start. See reports/tasks-api.log" >&2; exit 1; }

echo "Sample API running on http://localhost:${PORT} (pid ${PID})"
"$@"
