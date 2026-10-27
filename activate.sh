#!/usr/bin/env bash
set -euo pipefail

readonly SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly NIX_FEATURES="nix-command flakes"
readonly STATE_DIR="$HOME/.local/state/nix-workstation"

if [[ -z "${NIX_WORKSTATION_EXTRACTED_DIR:-}" && -L "$STATE_DIR/source" ]]; then
  immutable_source="$(readlink "$STATE_DIR/source")"
  exec env NIX_WORKSTATION_EXTRACTED_DIR="$SCRIPT_DIR" \
    /bin/bash "$immutable_source/activate.sh"
fi

readonly REPO_DIR="${NIX_WORKSTATION_EXTRACTED_DIR:-$SCRIPT_DIR}"

# Load integrity verification from the prepared immutable source, not the
# mutable extracted folder.
# shellcheck source=scripts/lib/source-integrity.sh
source "$SCRIPT_DIR/scripts/lib/source-integrity.sh"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This profile currently supports Apple Silicon macOS only." >&2
  exit 1
fi

if ! command -v nix >/dev/null 2>&1; then
  echo "Nix is unavailable. Run ./prepare.sh first." >&2
  exit 1
fi

if [[ -e /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh ]]; then
  # shellcheck disable=SC1091
  source /nix/var/nix/profiles/default/etc/profile.d/nix-daemon.sh
fi

cd "$REPO_DIR"

if [[ ! -f flake.lock || ! -f "$STATE_DIR/prepared-hash" || \
      ! -L "$STATE_DIR/source" || ! -L "$STATE_DIR/system" ]]; then
  echo "A completed preparation was not found. Run ./prepare.sh first." >&2
  exit 1
fi

configured_user="$(nix --extra-experimental-features "$NIX_FEATURES" \
  eval --raw --impure --expr "(import ${REPO_DIR}/host.nix).username")"
if [[ "$USER" != "$configured_user" ]]; then
  echo "host.nix is configured for '$configured_user', not '$USER'." >&2
  exit 1
fi

prepared_hash="$(<"$STATE_DIR/prepared-hash")"
prepared_source="$(readlink "$STATE_DIR/source")"
current_hash="$(calculate_source_hash "$REPO_DIR")"
source_hash="$(calculate_source_hash "$prepared_source")"
if [[ "$prepared_hash" != "$current_hash" || "$prepared_hash" != "$source_hash" ]]; then
  cat >&2 <<'EOF'
The extracted configuration or prepared Nix-store snapshot changed after
preparation. Nothing was activated. Run ./prepare.sh again to check, snapshot,
and build the current contents before activating.
EOF
  exit 1
fi

cat <<'EOF'
This will activate nix-darwin and Home Manager, install declared command-line
packages, replace managed configuration, and start configured services. GUI
applications are handled separately by scripts/provision-apps.sh.
Existing mutable Karabiner, Herdr, and Pi configuration will first be backed up
to ~/.nix-workstation-backup.
EOF
printf "Type ACTIVATE to continue: "
read -r confirmation
if [[ "$confirmation" != "ACTIVATE" ]]; then
  echo "Activation cancelled."
  exit 0
fi

backup_root="$HOME/.nix-workstation-backup"
if [[ ! -e "$backup_root/.complete" ]]; then
  mkdir -p \
    "$backup_root/karabiner" \
    "$backup_root/herdr" \
    "$backup_root/pi"
  [[ ! -e "$HOME/.config/karabiner/karabiner.json" ]] || \
    cp -p "$HOME/.config/karabiner/karabiner.json" "$backup_root/karabiner/"
  [[ ! -e "$HOME/.config/herdr/config.toml" ]] || \
    cp -p "$HOME/.config/herdr/config.toml" "$backup_root/herdr/"
  [[ ! -e "$HOME/.config/herdr/.plugins.lock" ]] || \
    cp -p "$HOME/.config/herdr/.plugins.lock" "$backup_root/herdr/"
  [[ ! -e "$HOME/.pi/agent" ]] || \
    cp -R "$HOME/.pi/agent" "$backup_root/pi/"
  touch "$backup_root/.complete"
fi

sudo nix --extra-experimental-features "$NIX_FEATURES" \
  run "$prepared_source#darwin-rebuild" -- \
  switch --flake "$prepared_source#work-mac"

mkdir -p "$HOME/.local/bin"
npm install --global --prefix "$HOME/.local" \
  @earendil-works/pi-coding-agent@1.3.0
npm install --prefix "$HOME/.pi/agent/npm"
npm install --prefix "$HOME/.pi/agent/extensions/diff-review"
(
  cd "$prepared_source/packages/cli-snippets"
  GOBIN="$HOME/.local/bin" go install .
)

if ! /bin/bash "$prepared_source/scripts/health-check.sh"; then
  echo "Activation completed, but the health check found missing items." >&2
  echo "Open a new terminal and run ./scripts/health-check.sh again." >&2
fi

cat <<'EOF'

Activation complete. Open a new terminal, then follow docs/manual-steps.md for
permissions, application sign-in, and Git identity setup.
EOF
