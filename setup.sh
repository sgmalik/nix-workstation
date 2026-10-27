#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This setup supports Apple Silicon macOS only." >&2
  exit 1
fi

cat <<'EOF'
This setup may launch Apple's Command Line Tools installer and the official
Homebrew installer, both of which can request administrator approval. It then
installs Brewfile tools plus the explicitly declared Claude Code CLI cask, then
deploys tracked configuration. It does not use Nix, install GUI applications,
start yabai/skhd, alter SIP, or grant macOS permissions.
Confirm company policy permits Homebrew and the listed public package sources.
EOF
printf "Type SETUP to continue: "
read -r confirmation
if [[ "$confirmation" != "SETUP" ]]; then
  echo "Setup cancelled without making changes."
  exit 0
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Starting Apple's Command Line Tools installer."
  echo "Run setup.sh again after that installation finishes."
  xcode-select --install
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  cat <<'EOF'
Homebrew is not installed. The official Homebrew installer will run next and
may request administrator approval. No Nix components will be installed.
EOF
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
fi

eval "$(/opt/homebrew/bin/brew shellenv)"

HOMEBREW_BUNDLE_NO_UPGRADE=1 brew bundle install \
  --file="$REPO_DIR/Brewfile" \
  --no-upgrade

/bin/bash "$REPO_DIR/scripts/deploy-config.sh"
/bin/bash "$REPO_DIR/scripts/install-user-tools.sh"
/bin/bash "$REPO_DIR/scripts/record-versions.sh"

if ! /bin/bash "$REPO_DIR/scripts/health-check.sh"; then
  echo "Setup completed, but the health check found missing or inactive items." >&2
  echo "Review the report; remaining IT apps and services are intentionally separate." >&2
fi

cat <<'EOF'

Command-line setup is complete.

Next:
  1. Run ./scripts/provision-apps.sh and give its missing-app list to IT.
  2. Read docs/manual-steps.md.
  3. Run ./scripts/services.sh only after permissions/policy are confirmed.
  4. Open a new terminal and authenticate approved applications.
EOF
