#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_dir"

nix flake update
nix flake check
darwin-rebuild build --flake .#work-mac

cat <<'EOF'
Update builds successfully. Review the lock-file diff, then apply it with:
  ./scripts/rebuild.sh
EOF
