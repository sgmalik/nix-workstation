#!/usr/bin/env bash
set -euo pipefail

if [[ "${1:-}" == "-h" || "${1:-}" == "--help" ]]; then
  echo "Usage: $0"
  echo "Audits IT-provisioned applications; never installs or modifies them."
  exit 0
fi
if [[ $# -ne 0 ]]; then
  echo "This script is audit-only and accepts no installation options." >&2
  exit 2
fi

if [[ "$(uname -s)" != "Darwin" || "$(uname -m)" != "arm64" ]]; then
  echo "This script supports Apple Silicon macOS only." >&2
  exit 1
fi

is_installed() {
  case "$1" in
    "Claude Code")
      command -v claude >/dev/null 2>&1 || [[ -x /usr/local/bin/claude || -x /opt/homebrew/bin/claude ]]
      ;;
    "Docker Desktop")
      [[ -d "/Applications/Docker.app" ]]
      ;;
    "Dropzone")
      [[ -d "/Applications/Dropzone 4.app" || -d "/Applications/Dropzone.app" ]]
      ;;
    "JetBrains Mono Nerd Font")
      compgen -G "$HOME/Library/Fonts/*JetBrainsMono*Nerd*" >/dev/null || \
        compgen -G "/Library/Fonts/*JetBrainsMono*Nerd*" >/dev/null
      ;;
    "Karabiner-Elements and EventViewer")
      [[ -d "/Applications/Karabiner-Elements.app" && \
         -d "/Applications/Karabiner-EventViewer.app" ]]
      ;;
    "MacTeX")
      [[ -x "/Library/TeX/texbin/pdflatex" ]]
      ;;
    "Quarto")
      command -v quarto >/dev/null 2>&1 || [[ -x "/Applications/quarto/bin/quarto" ]]
      ;;
    "Raycast")
      [[ -d "/Applications/Raycast.app" ]]
      ;;
    "WezTerm")
      [[ -d "/Applications/WezTerm.app" ]]
      ;;
  esac
}

applications=(
  "Claude Code"
  "Docker Desktop"
  "Dropzone"
  "JetBrains Mono Nerd Font"
  "Karabiner-Elements and EventViewer"
  "MacTeX"
  "Quarto"
  "Raycast"
  "WezTerm"
)
missing=()

printf 'IT application audit\n'
for application in "${applications[@]}"; do
  if is_installed "$application"; then
    printf '  present  %s\n' "$application"
  else
    printf '  missing  %s\n' "$application"
    missing+=("$application")
  fi
done

if (( ${#missing[@]} == 0 )); then
  echo "All requested applications are present."
else
  printf '\nRequest these missing items from IT:\n'
  printf '  %s\n' "${missing[@]}"
fi

cat <<'EOF'

Audit complete. No applications were installed, upgraded, removed, or changed.
EOF
