# shellcheck shell=bash
# Loads .env into the current shell WITHOUT overriding values that are already set.
# So: on your Mac, .env provides the values; in CI, GitHub variables/secrets win.
# Usage (from the repo root): . scripts/env.sh
if [ -f .env ]; then
  while IFS='=' read -r key value || [ -n "$key" ]; do
    case "$key" in ''|\#*) continue ;; esac
    if [ -z "$(printenv "$key")" ]; then
      export "$key=$value"
    fi
  done < .env
fi
