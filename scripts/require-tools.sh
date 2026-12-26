#!/usr/bin/env bash
# Fails (exit 1) if any named tool is missing, listing every missing one and how to install it.
# Used before scans, so a missing scanner can never look like a clean result.
#
# Usage: bash scripts/require-tools.sh gitleaks semgrep trivy govulncheck
set -uo pipefail
. "$(dirname "$0")/tool-versions.env"

hint() {
  case "$1" in
    govulncheck) echo "go install golang.org/x/vuln/cmd/govulncheck@v$PINNED_GOVULNCHECK (and add \$(go env GOPATH)/bin to PATH)" ;;
    gitleaks|semgrep|trivy|k6) echo "brew install $1" ;;
    docker) echo "brew install docker colima && colima start" ;;
    *) echo "see docs/walkthrough.md" ;;
  esac
}

missing=0
for tool in "$@"; do
  if ! command -v "$tool" >/dev/null 2>&1; then
    echo "MISSING: $tool is required for this check. Install: $(hint "$tool")" >&2
    missing=1
  fi
done
[ "$missing" -eq 0 ] || { echo "Stopped: a required tool is missing, so this check cannot run. It is NOT a pass." >&2; exit 1; }
