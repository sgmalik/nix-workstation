#!/usr/bin/env bash
set -euo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_dir"

nix flake check
darwin-rebuild build --flake .#work-mac
sudo darwin-rebuild switch --flake .#work-mac
