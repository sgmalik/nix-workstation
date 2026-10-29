#!/usr/bin/env bash
set -euo pipefail

readonly REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
readonly TIMESTAMP="$(date +%Y%m%d-%H%M%S)"
readonly BACKUP_ROOT="$HOME/.local/state/nix-workstation/backups/$TIMESTAMP"

RSYNC="/usr/bin/rsync"
if command -v brew >/dev/null 2>&1; then
  brew_rsync_prefix="$(brew --prefix rsync 2>/dev/null || true)"
  if [[ -n "$brew_rsync_prefix" && -x "$brew_rsync_prefix/bin/rsync" ]]; then
    RSYNC="$brew_rsync_prefix/bin/rsync"
  fi
fi
readonly RSYNC

backed_up=0
backup_path() {
  local target="$1"
  local relative destination
  [[ -e "$target" || -L "$target" ]] || return 0
  relative="${target#"$HOME"/}"
  destination="$BACKUP_ROOT/$relative"
  mkdir -p "$(dirname "$destination")"
  if [[ -d "$target" && ! -L "$target" ]]; then
    mkdir -p "$destination"
    "$RSYNC" -a --exclude node_modules "$target/" "$destination/"
  else
    cp -P "$target" "$destination"
  fi
  backed_up=1
}

install_file() {
  local source="$1"
  local target="$2"
  local mode="${3:-0644}"
  backup_path "$target"
  mkdir -p "$(dirname "$target")"
  install -m "$mode" "$source" "$target"
}

sync_directory() {
  local source="$1"
  local target="$2"
  backup_path "$target"
  mkdir -p "$target"
  "$RSYNC" -a --exclude node_modules "$source/" "$target/"
}

# Fully managed configuration directories and files.
sync_directory "$REPO_DIR/config/nvim" "$HOME/.config/nvim"
install_file "$REPO_DIR/config/wezterm/wezterm.lua" "$HOME/.config/wezterm/wezterm.lua"
install_file "$REPO_DIR/config/yabai/yabairc" "$HOME/.config/yabai/yabairc" 0755
install_file "$REPO_DIR/config/skhd/skhdrc" "$HOME/.config/skhd/skhdrc"
install_file "$REPO_DIR/config/tmux/tmux.conf" "$HOME/.tmux.conf"
install_file "$REPO_DIR/config/zsh/zshrc" "$HOME/.zshrc"
legacy_zsh_init="$HOME/.config/zsh/init.zsh"
if [[ -e "$legacy_zsh_init" || -L "$legacy_zsh_init" ]]; then
  backup_path "$legacy_zsh_init"
  rm -f "$legacy_zsh_init"
fi
install_file "$REPO_DIR/config/karabiner/karabiner.json" "$HOME/.config/karabiner/karabiner.json"
install_file "$REPO_DIR/config/herdr/config.toml" "$HOME/.config/herdr/config.toml"
install_file "$REPO_DIR/config/herdr/.plugins.lock" "$HOME/.config/herdr/.plugins.lock"

# Only portable Pi configuration is managed. Authentication, sessions, logs,
# caches, and other runtime state remain untouched.
pi_directories=(
  agents extensions optional-agents optional-context optional-extensions
  optional-prompts optional-skills provider-agents themes
)
for directory in "${pi_directories[@]}"; do
  sync_directory "$REPO_DIR/config/pi/$directory" "$HOME/.pi/agent/$directory"
done
for file in APPEND_SYSTEM.md router-models.json settings.json; do
  install_file "$REPO_DIR/config/pi/$file" "$HOME/.pi/agent/$file"
done
for file in package.json package-lock.json .npmrc; do
  install_file "$REPO_DIR/config/pi/npm/$file" "$HOME/.pi/agent/npm/$file"
done

# User-facing helper scripts only; repository maintenance scripts stay in the
# extracted workstation folder.
helper_scripts=(
  aliases-help.sh
  fzf_listoldfiles.sh
  fzf-git-help.sh
  fzf-git.sh
  tmux-sessionizer
  wezterm-help.sh
  wt.zsh
  yabai-help.sh
  zoxide_open_files_nvim.sh
  zoxide_openfiles_nvim.sh
)
mkdir -p "$HOME/scripts"
for script in "${helper_scripts[@]}"; do
  install_file "$REPO_DIR/scripts/$script" "$HOME/scripts/$script" 0755
done

if [[ "$backed_up" -eq 1 ]]; then
  echo "Existing managed files were backed up to:"
  echo "  $BACKUP_ROOT"
else
  rmdir "$BACKUP_ROOT" 2>/dev/null || true
fi

echo "Configuration deployment complete."
