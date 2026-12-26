#!/usr/bin/env bash
# One-time setup for the QA Starter Pack on an Apple Silicon Mac.
# Run from the repo root:  make setup   (or: bash setup/install-mac.sh)
# Safe to re-run: every step skips what is already installed.

set -euo pipefail

step() { printf "\n\033[1;34m==> %s\033[0m\n" "$1"; }
note() { printf "\033[0;33m    %s\033[0m\n" "$1"; }

if [ "$(uname -s)" != "Darwin" ]; then
  echo "This script is for macOS. On Linux, install the tools listed in setup/Brewfile with your package manager." >&2
  exit 1
fi

REPO_ROOT="$(cd "$(dirname "$0")/.." && pwd)"
SHELL_RC="$HOME/.zshrc"
cd "$REPO_ROOT"

# 1. Xcode Command Line Tools -------------------------------------------------
step "1/10 Xcode Command Line Tools"
if xcode-select -p >/dev/null 2>&1; then
  echo "    Already installed."
else
  xcode-select --install || true
  note "A window opened. Finish the install there, then run this script again."
  exit 0
fi

# 2. Full Xcode (iOS Simulator) -------------------------------------------------
step "2/10 Xcode (needed for the iOS Simulator)"
if [ -d "/Applications/Xcode.app" ]; then
  echo "    Xcode found. Accepting licence and finishing first-launch setup (asks for your Mac password)."
  sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
  sudo xcodebuild -license accept || true
  xcodebuild -runFirstLaunch || true
else
  note "Xcode is not installed. Get it from the Mac App Store, open it once, then run this script again."
  note "Continuing with everything else for now; iOS testing won't work until Xcode is installed."
fi

# 3. Homebrew -------------------------------------------------------------------
step "3/10 Homebrew (package manager)"
if ! command -v brew >/dev/null 2>&1; then
  # Homebrew's official installer. It has no other install method; the script is served by GitHub over HTTPS
  # from Homebrew's own repository. Accepted risk, reviewed by hand.
  # nosemgrep: bash.curl.security.curl-pipe-bash.curl-pipe-bash
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  grep -qxF 'eval "$(/opt/homebrew/bin/brew shellenv)"' "$SHELL_RC" 2>/dev/null || \
    echo 'eval "$(/opt/homebrew/bin/brew shellenv)"' >> "$SHELL_RC"
  eval "$(/opt/homebrew/bin/brew shellenv)"
else
  echo "    Already installed. Updating package list..."
  brew update
fi

# 4. Tools from the Brewfile ------------------------------------------------------
step "4/10 Tools from setup/Brewfile (this is the long step)"
# Maestro comes from its maker's own Homebrew "tap". Homebrew only installs from a third-party tap after
# you trust it, so we trust exactly this one tap (published by mobile.dev, the makers of Maestro).
brew tap mobile-dev-inc/tap
brew trust mobile-dev-inc/tap
brew bundle --file="$REPO_ROOT/setup/Brewfile"

# 5. Environment variables ------------------------------------------------------------
step "5/10 Environment variables (added to ~/.zshrc once)"
add_line() { grep -qxF "$1" "$SHELL_RC" 2>/dev/null || echo "$1" >> "$SHELL_RC"; }
add_line '# --- QA Starter Pack ---'
add_line 'export PATH="/opt/homebrew/opt/node@22/bin:/opt/homebrew/opt/python@3.12/libexec/bin:$PATH"'
add_line 'export JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null)"'
add_line 'export ANDROID_HOME="$HOME/Library/Android/sdk"'
add_line 'export PATH="$ANDROID_HOME/emulator:$ANDROID_HOME/platform-tools:$ANDROID_HOME/cmdline-tools/latest/bin:$PATH"'
add_line 'export PATH="$HOME/.maestro/bin:$HOME/go/bin:$PATH"'
# Apply to this run too
export PATH="/opt/homebrew/opt/node@22/bin:/opt/homebrew/opt/python@3.12/libexec/bin:$HOME/.maestro/bin:$HOME/go/bin:$PATH"
JAVA_HOME="$(/usr/libexec/java_home -v 17 2>/dev/null || true)"
export JAVA_HOME

# 6. Go security tool -------------------------------------------------------------------
step "6/10 govulncheck (Go's official vulnerability checker)"
. "$REPO_ROOT/scripts/tool-versions.env"
go install "golang.org/x/vuln/cmd/govulncheck@v$PINNED_GOVULNCHECK"

# 7. Maestro -------------------------------------------------------------------------------
step "7/10 Maestro (mobile test runner)"
if command -v maestro >/dev/null 2>&1; then
  maestro --version
else
  note "Maestro wasn't installed by the Brewfile. Run: brew tap mobile-dev-inc/tap && brew install mobile-dev-inc/tap/maestro"
fi

# 8. Project dependencies -----------------------------------------------------------------
step "8/10 Project dependencies (Node packages, Playwright browsers, Python packages, Go modules)"
npm install
make browsers   # the browsers for the Playwright version pinned in package-lock.json
python3 -m venv .venv
.venv/bin/pip install --quiet --upgrade pip
.venv/bin/pip install --quiet -r services/python-tasks/requirements.txt -r scripts/requirements.txt
(cd services/go-tasks && go mod download)

# 9. Settings file ----------------------------------------------------------------------------
step "9/10 Settings file (.env)"
if [ -f .env ]; then
  echo "    .env already exists - left unchanged."
else
  cp .env.example .env
  echo "    Created .env from .env.example."
fi

# 10. Manual steps ------------------------------------------------------------------------------
step "10/10 Manual steps left (do these once)"
cat <<'EOF'
    a) Open Android Studio, finish the setup wizard (it downloads the Android SDK), then:
       More Actions > Virtual Device Manager > create at least one phone (e.g. Pixel 8, latest Android).
    b) Xcode > Settings > Components: make sure an iOS Simulator runtime is downloaded.
    c) Start the container runtime once (needed for security scans):  colima start
    d) Open a NEW terminal window, go to this folder, and run:  make verify
EOF

printf "\n\033[1;32mInstall finished.\033[0m\n"
