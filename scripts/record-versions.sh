#!/usr/bin/env bash
set -euo pipefail

readonly STATE_DIR="$HOME/.local/state/nix-workstation"
export PATH="$(brew --prefix node@22)/bin:$HOME/.local/bin:$PATH"
mkdir -p "$STATE_DIR"

brew list --versions > "$STATE_DIR/brew-versions.txt"
{
  printf 'captured_at=%s\n' "$(date -u +%Y-%m-%dT%H:%M:%SZ)"
  printf 'claude=%s\n' "$(claude --version 2>/dev/null || echo missing)"
  printf 'node=%s\n' "$(node --version 2>/dev/null || echo missing)"
  printf 'npm=%s\n' "$(npm --version 2>/dev/null || echo missing)"
  printf 'go=%s\n' "$(go version 2>/dev/null || echo missing)"
  printf 'python=%s\n' "$(python3 --version 2>/dev/null || echo missing)"
  printf 'pi=%s\n' "$(pi --version 2>/dev/null || echo missing)"
  printf 'yarn=%s\n' "$(yarn --version 2>/dev/null || echo missing)"
} > "$STATE_DIR/tool-versions.txt"

echo "Installed versions recorded under $STATE_DIR."
