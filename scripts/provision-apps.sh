#!/usr/bin/env bash
set -euo pipefail

mode="audit"
case "${1:-}" in
  "") ;;
  --install-missing) mode="install" ;;
  -h|--help)
    cat <<'EOF'
Usage:
  ./scripts/provision-apps.sh                    Audit required applications
  ./scripts/provision-apps.sh --install-missing  Install missing apps with Homebrew

Audit mode never installs or modifies applications.
EOF
    exit 0
    ;;
  *)
    echo "Unknown option: $1" >&2
    exit 2
    ;;
esac

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This script supports Apple Silicon macOS only." >&2
  exit 1
fi

is_installed() {
  case "$1" in
    claude-code)
      command -v claude >/dev/null 2>&1
      ;;
    docker-desktop)
      [[ -d "/Applications/Docker.app" ]]
      ;;
    dropzone)
      [[ -d "/Applications/Dropzone 4.app" || -d "/Applications/Dropzone.app" ]]
      ;;
    karabiner-elements)
      [[ -d "/Applications/Karabiner-Elements.app" ]]
      ;;
    mactex)
      [[ -x "/Library/TeX/texbin/pdflatex" ]]
      ;;
    raycast)
      [[ -d "/Applications/Raycast.app" ]]
      ;;
    wezterm)
      [[ -d "/Applications/WezTerm.app" ]]
      ;;
  esac
}

casks=(
  claude-code
  docker-desktop
  dropzone
  karabiner-elements
  mactex
  raycast
  wezterm
)
missing=()

printf 'Application audit\n'
for cask in "${casks[@]}"; do
  if is_installed "$cask"; then
    printf '  present  %s\n' "$cask"
  else
    printf '  missing  %s\n' "$cask"
    missing+=("$cask")
  fi
done

if (( ${#missing[@]} == 0 )); then
  echo "All required applications are present."
  exit 0
fi

printf '\nMissing applications for IT provisioning:\n'
printf '  %s\n' "${missing[@]}"

if [[ "$mode" == "audit" ]]; then
  cat <<'EOF'

No applications were installed. After IT provisioning, run this audit again.
If personal Homebrew cask installation is permitted, use:
  ./scripts/provision-apps.sh --install-missing
EOF
  exit 0
fi

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is unavailable. Run ./prepare.sh first or ask IT to provision the apps." >&2
  exit 1
fi

printf '\nType INSTALL to install the missing casks with Homebrew: '
read -r confirmation
if [[ "$confirmation" != "INSTALL" ]]; then
  echo "Installation cancelled."
  exit 0
fi

for cask in "${missing[@]}"; do
  brew install --cask "$cask"
done

printf '\nInstallation finished. Re-running the audit.\n\n'
exec "$0"
