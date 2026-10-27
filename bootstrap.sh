#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This profile currently supports Apple Silicon macOS only." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Installing Apple's Command Line Tools. Re-run bootstrap after installation finishes."
  xcode-select --install
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  echo "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

if ! command -v nix >/dev/null 2>&1; then
  echo "Installing Nix in multi-user mode..."
  sh <(curl -L https://nixos.org/nix/install) --daemon
fi

if [[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  # shellcheck disable=SC1091
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

cd "$REPO_DIR"

if [[ ! -f flake.lock ]]; then
  echo "Creating the initial dependency lock file..."
  nix --extra-experimental-features "nix-command flakes" flake lock
fi

nix --extra-experimental-features "nix-command flakes" flake check
sudo nix --extra-experimental-features "nix-command flakes" \
  run github:nix-darwin/nix-darwin#darwin-rebuild -- \
  switch --flake "$REPO_DIR#work-mac"

mkdir -p "$HOME/.local/bin"
npm install --global --prefix "$HOME/.local" \
  @earendil-works/pi-coding-agent@1.3.0
npm install --prefix "$HOME/.pi/agent/npm"
npm install --prefix "$HOME/.pi/agent/extensions/diff-review"
(
  cd "$REPO_DIR/packages/cli-snippets"
  GOBIN="$HOME/.local/bin" go install .
)

"$REPO_DIR/scripts/health-check.sh"

cat <<'EOF'

Bootstrap complete.

Manual macOS security steps remain:
  1. Open Karabiner-Elements once and grant its requested permissions.
  2. Grant Accessibility to yabai, skhd, Karabiner, and your terminal.
  3. Grant Input Monitoring to Karabiner and skhd if prompted.
  4. Configure Git identity for this machine.
  5. Authenticate GitHub, Claude Code, Pi, Docker, Dropzone, and Raycast.

See docs/manual-steps.md for details.
EOF
