#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

cat <<'EOF'
bootstrap.sh now performs preparation only. It will install prerequisites,
generate the lock file, check the flake, and build the proposed configuration.
It will not activate nix-darwin or replace active configuration.
EOF

"$REPO_DIR/prepare.sh"
