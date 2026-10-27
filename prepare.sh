#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly NIX_FEATURES="nix-command flakes"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This profile currently supports Apple Silicon macOS only." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Installing Apple's Command Line Tools. Re-run prepare.sh after installation finishes."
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

configured_user="$(nix --extra-experimental-features "$NIX_FEATURES" \
  eval --raw --impure --expr "(import ${REPO_DIR}/host.nix).username")"
if [[ "$USER" != "$configured_user" ]]; then
  cat >&2 <<EOF
host.nix is configured for '$configured_user', but the current macOS user is '$USER'.
Update username in host.nix, then run prepare.sh again.
EOF
  exit 1
fi

if [[ ! -f flake.lock ]]; then
  echo "Creating flake.lock..."
  nix --extra-experimental-features "$NIX_FEATURES" flake lock
fi

nix --extra-experimental-features "$NIX_FEATURES" flake check
nix --extra-experimental-features "$NIX_FEATURES" \
  build .#darwinConfigurations.work-mac.system --out-link result
nix --extra-experimental-features "$NIX_FEATURES" \
  build .#darwin-rebuild --no-link

rm -f .prepared-commit
if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
  cat <<'EOF'

The build succeeded and nothing was activated, but the repository has changes.
Review them, commit and push flake.lock, then run ./prepare.sh once more. The
second clean build records the exact commit that activate.sh is allowed to use.
EOF
else
  git rev-parse HEAD > .prepared-commit
  cat <<'EOF'

Preparation succeeded. Nothing from nix-darwin was activated. The exact clean
commit and pinned activation tool were built and recorded.

Review docs/manual-steps.md, then run ./activate.sh only when ready to change
the active system.
EOF
fi
