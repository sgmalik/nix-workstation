#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

cat <<'EOF'
This updates Homebrew metadata and upgrades Brewfile command-line packages.
Homebrew is rolling-release, so this can change tool versions. GUI applications
are not included.
EOF
printf "Type UPDATE to continue: "
read -r confirmation
if [[ "$confirmation" != "UPDATE" ]]; then
  echo "Update cancelled."
  exit 0
fi

brew update
brew bundle install --upgrade --file="$REPO_DIR/Brewfile"
/bin/bash "$REPO_DIR/scripts/rebuild.sh"
