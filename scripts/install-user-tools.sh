#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is unavailable. Run setup.sh first." >&2
  exit 1
fi

export PATH="$(brew --prefix node@22)/bin:$HOME/.local/bin:$PATH"
mkdir -p "$HOME/.local/bin"

echo "Installing pinned Pi and Yarn command-line packages..."
npm install --global --prefix "$HOME/.local" --no-audit --no-fund \
  @earendil-works/pi-coding-agent@1.3.0 \
  yarn@1.22.22

echo "Installing locked Pi extension dependencies..."
(
  cd "$HOME/.pi/agent/npm"
  npm ci --legacy-peer-deps --no-audit --no-fund
)

echo "Installing locked diff-review dependencies..."
(
  cd "$HOME/.pi/agent/extensions/diff-review"
  npm ci --no-audit --no-fund
)

echo "Building cli-snippets..."
(
  cd "$REPO_DIR/packages/cli-snippets"
  GOBIN="$HOME/.local/bin" go install .
)
