#!/usr/bin/env bash
# Checks that the Playwright browsers on this machine are the ones for the Playwright version pinned in
# package-lock.json. A mismatch makes every browser test error out before reaching its assertion, so this
# stops early with one clear message instead.
#
# Usage: bash scripts/check-browsers.sh chromium [firefox webkit]
set -uo pipefail

[ -d node_modules/@playwright/test ] || { echo "Playwright is not installed here. Run: make install" >&2; exit 1; }

missing=()
for browser in "${@:-chromium}"; do
  path=$(node -e "const p=require('@playwright/test'); try { console.log(p['$browser'].executablePath()) } catch (e) { console.log('') }")
  if [ -z "$path" ] || [ ! -e "$path" ]; then
    missing+=("$browser")
  fi
done

if [ "${#missing[@]}" -gt 0 ]; then
  version=$(npx --no-install playwright --version 2>/dev/null)
  echo "BLOCKED: browsers for ${version:-the pinned Playwright} are not installed: ${missing[*]}." >&2
  echo "Fix: make browsers   (installs the browsers that match this repo's pinned Playwright version)" >&2
  exit 1
fi
