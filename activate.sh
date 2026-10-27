#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly NIX_FEATURES="nix-command flakes"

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

if [[ ! -f flake.lock || ! -f .prepared-commit || ! -L result ]]; then
  echo "A completed clean preparation was not found. Run ./prepare.sh first." >&2
  exit 1
fi

configured_user="$(nix --extra-experimental-features "$NIX_FEATURES" \
  eval --raw --impure --expr "(import ${REPO_DIR}/host.nix).username")"
if [[ "$USER" != "$configured_user" ]]; then
  echo "host.nix is configured for '$configured_user', not '$USER'." >&2
  exit 1
fi

if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
  echo "The repository changed after preparation. Commit/revert changes and run ./prepare.sh again." >&2
  exit 1
fi

prepared_commit="$(<.prepared-commit)"
current_commit="$(git rev-parse HEAD)"
if [[ "$prepared_commit" != "$current_commit" ]]; then
  echo "HEAD differs from the prepared commit. Run ./prepare.sh again." >&2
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
  run .#darwin-rebuild -- switch --flake "$REPO_DIR#work-mac"

mkdir -p "$HOME/.local/bin"
npm install --global --prefix "$HOME/.local" \
  @earendil-works/pi-coding-agent@1.3.0
npm install --prefix "$HOME/.pi/agent/npm"
npm install --prefix "$HOME/.pi/agent/extensions/diff-review"
(
  cd "$REPO_DIR/packages/cli-snippets"
  GOBIN="$HOME/.local/bin" go install .
)

if ! "$REPO_DIR/scripts/health-check.sh"; then
  echo "Activation completed, but the health check found missing items." >&2
  echo "Open a new terminal and run ./scripts/health-check.sh again." >&2
fi

cat <<'EOF'

Activation complete. Open a new terminal, then follow docs/manual-steps.md for
permissions, application sign-in, and Git identity setup.
EOF
