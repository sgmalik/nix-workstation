#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
readonly DEFAULT_OUTPUT="$HOME/Desktop/nix-workstation-$TIMESTAMP.zip"
output="${1:-$DEFAULT_OUTPUT}"

if ! command -v git >/dev/null 2>&1; then
  echo "Git is required to create a clean archive from the committed repository." >&2
  exit 1
fi

cd "$REPO_DIR"

if [[ -n "$(git status --porcelain --untracked-files=normal)" ]]; then
  echo "The repository has uncommitted files. Commit or remove them before exporting." >&2
  exit 1
fi

mkdir -p "$(dirname "$output")"
output="$(cd "$(dirname "$output")" && pwd)/$(basename "$output")"
rm -f "$output"

git archive \
  --format=zip \
  --prefix=nix-workstation/ \
  --output="$output" \
  HEAD

printf 'Created transfer archive:\n  %s\n\nSHA-256:\n  ' "$output"
/usr/bin/shasum -a 256 "$output" | cut -d ' ' -f 1

cat <<'EOF'

The archive contains committed source files only. It excludes .git, credentials,
sessions, logs, caches, node_modules, and local build state.
EOF
