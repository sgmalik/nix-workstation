#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly NIX_FEATURES="nix-command flakes"
readonly STATE_DIR="$HOME/.local/state/nix-workstation"

# shellcheck source=scripts/lib/source-integrity.sh
source "$REPO_DIR/scripts/lib/source-integrity.sh"

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This profile currently supports Apple Silicon macOS only." >&2
  exit 1
fi

if ! xcode-select -p >/dev/null 2>&1; then
  echo "Installing Apple's Command Line Tools. Re-run prepare.sh after installation finishes."
  xcode-select --install
  exit 0
fi

configured_user="$(/usr/bin/python3 - "$REPO_DIR/host.nix" <<'PY'
import pathlib
import re
import sys

contents = pathlib.Path(sys.argv[1]).read_text()
match = re.search(r'username\s*=\s*"([^"]+)"\s*;', contents)
if match is None:
    raise SystemExit("Could not read username from host.nix")
print(match.group(1))
PY
)"

if [[ "$USER" != "$configured_user" ]]; then
  cat <<EOF
host.nix is configured for '$configured_user', but this Mac uses '$USER'.
EOF
  printf "Update host.nix to use '%s'? [y/N] " "$USER"
  read -r update_host
  if [[ "$update_host" != "y" && "$update_host" != "Y" ]]; then
    echo "Preparation cancelled without changing host.nix."
    exit 0
  fi

  if [[ ! "$USER" =~ ^[A-Za-z0-9._-]+$ ]]; then
    echo "The current username contains unsupported characters: $USER" >&2
    exit 1
  fi

  cat > "$REPO_DIR/host.nix" <<EOF
{
  username = "$USER";
  system = "aarch64-darwin";
}
EOF
  echo "Updated host.nix for '$USER'."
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
  echo "Nix evaluated an unexpected username from host.nix." >&2
  exit 1
fi

if [[ ! -f flake.lock ]]; then
  echo "Creating flake.lock..."
  nix --extra-experimental-features "$NIX_FEATURES" flake lock
fi

mkdir -p "$STATE_DIR"
rm -f "$STATE_DIR/prepared-hash" "$STATE_DIR/source" "$STATE_DIR/system"

archive_json="$(nix --extra-experimental-features "$NIX_FEATURES" \
  flake archive --json .)"
prepared_source="$(/usr/bin/python3 -c \
  'import json, sys; print(json.load(sys.stdin)["path"])' <<<"$archive_json")"
nix-store --add-root "$STATE_DIR/source" --indirect --realise "$prepared_source" \
  >/dev/null

nix --extra-experimental-features "$NIX_FEATURES" flake check "$prepared_source"
nix --extra-experimental-features "$NIX_FEATURES" \
  build "$prepared_source#darwinConfigurations.work-mac.system" \
  --out-link "$STATE_DIR/system"
nix --extra-experimental-features "$NIX_FEATURES" \
  build "$prepared_source#darwin-rebuild" --no-link

prepared_hash="$(calculate_source_hash "$prepared_source")"
current_hash="$(calculate_source_hash "$REPO_DIR")"
if [[ "$prepared_hash" != "$current_hash" ]]; then
  cat >&2 <<'EOF'
The extracted folder changed while preparation was running, or it contains files
that were not included in the Nix source snapshot. Nothing was activated. Review
the folder and run ./prepare.sh again when it is stable.
EOF
  exit 1
fi
printf '%s\n' "$prepared_hash" > "$STATE_DIR/prepared-hash"

cat <<EOF

Preparation succeeded. Nothing from nix-darwin was activated. The exact source
was copied to the immutable Nix store, and its SHA-256 content hash was recorded
outside the extracted folder at:
  $STATE_DIR/prepared-hash

Do not edit or replace files in this folder before activation. Review
README.md and docs/manual-steps.md, audit applications, and run ./activate.sh
only when ready to change the active system.
EOF
