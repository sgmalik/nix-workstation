#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is unavailable. Run setup.sh first." >&2
  exit 1
fi

HOMEBREW_BUNDLE_NO_UPGRADE=1 brew bundle install \
  --file="$REPO_DIR/Brewfile" \
  --no-upgrade
/bin/bash "$REPO_DIR/scripts/deploy-config.sh"
/bin/bash "$REPO_DIR/scripts/install-user-tools.sh"
/bin/bash "$REPO_DIR/scripts/record-versions.sh"
/bin/bash "$REPO_DIR/scripts/health-check.sh"
