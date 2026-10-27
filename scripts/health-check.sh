#!/usr/bin/env bash
set -uo pipefail

repo_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
failed=0

if command -v brew >/dev/null 2>&1; then
  export PATH="$(brew --prefix node@22 2>/dev/null)/bin:$HOME/.local/bin:$PATH"
  if brew bundle check --file="$repo_dir/Brewfile" >/dev/null 2>&1; then
    echo "Brewfile: all declared command-line packages are installed"
  else
    echo "Brewfile: one or more declared packages are missing"
    failed=1
  fi
else
  echo "Homebrew: missing"
  failed=1
fi

commands=(
  ag bat bun clang-format claude cmake ctags eza fd ffmpeg fswatch fzf gh git gmake
  go golangci-lint gopls herdr hx jq lazygit magick node npm nvim pandoc
  pdftotext pi pipx pre-commit python3 rg ruff shellcheck skhd spf sqlc tmux
  typst uv vim watchman yabai yarn zoxide zsh
)

printf '\nCommands\n'
for command_name in "${commands[@]}"; do
  if command -v "$command_name" >/dev/null 2>&1; then
    printf '  ok       %s\n' "$command_name"
  else
    printf '  missing  %s\n' "$command_name"
    failed=1
  fi
done

printf '\nConfiguration\n'
paths=(
  "$HOME/.zshrc"
  "$HOME/.tmux.conf"
  "$HOME/.config/karabiner/karabiner.json"
  "$HOME/.config/nvim/init.lua"
  "$HOME/.config/wezterm/wezterm.lua"
  "$HOME/.config/yabai/yabairc"
  "$HOME/.pi/agent/settings.json"
)
for path in "${paths[@]}"; do
  if [[ -e "$path" ]]; then
    printf '  ok       %s\n' "$path"
  else
    printf '  missing  %s\n' "$path"
    failed=1
  fi
done

printf '\nServices (informational)\n'
if command -v brew >/dev/null 2>&1; then
  services_output="$(brew services list)"
  for service in yabai skhd; do
    service_line="$(printf '%s\n' "$services_output" | grep -E "^${service}[[:space:]]" || true)"
    if [[ -z "$service_line" ]]; then
      printf '  unavailable  %s\n' "$service"
    elif [[ "$service_line" == *" started "* ]]; then
      printf '  started      %s\n' "$service"
    else
      printf '  stopped      %s\n' "$service"
    fi
  done
fi

printf '\nGUI applications are audited separately with scripts/provision-apps.sh.\n'
exit "$failed"
