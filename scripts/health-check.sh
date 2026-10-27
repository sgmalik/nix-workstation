#!/usr/bin/env bash
set -uo pipefail

commands=(
  bat bun clang-format claude cmake docker fd fzf gh git go golangci-lint gopls
  herdr jq lazygit node npm nvim pandoc pdflatex pi pipx pre-commit python3 quarto
  rg ruff shellcheck sqlc tmux typst uv wezterm yabai yarn zoxide zsh
)
apps=(
  "Docker.app"
  "Dropzone 4.app"
  "Karabiner-Elements.app"
  "Karabiner-EventViewer.app"
  "Raycast.app"
  "WezTerm.app"
)

failed=0
printf 'Commands\n'
for command_name in "${commands[@]}"; do
  if command -v "$command_name" >/dev/null 2>&1; then
    printf '  ok       %s\n' "$command_name"
  else
    printf '  missing  %s\n' "$command_name"
    failed=1
  fi
done

printf '\nApplications\n'
for app in "${apps[@]}"; do
  if [[ -d "/Applications/$app" ]]; then
    printf '  ok       %s\n' "$app"
  else
    printf '  missing  %s\n' "$app"
    failed=1
  fi
done

printf '\nConfiguration\n'
for path in \
  "$HOME/.config/karabiner/karabiner.json" \
  "$HOME/.config/nvim/init.lua" \
  "$HOME/.config/wezterm/wezterm.lua" \
  "$HOME/.config/yabai/yabairc" \
  "$HOME/.pi/agent/settings.json"; do
  if [[ -e "$path" ]]; then
    printf '  ok       %s\n' "$path"
  else
    printf '  missing  %s\n' "$path"
    failed=1
  fi
done

exit "$failed"
