#!/usr/bin/env bash
set -euo pipefail

readonly BACKUPS_DIR="$HOME/.local/state/nix-workstation/backups"
requested="${1:-latest}"

if [[ ! -d "$BACKUPS_DIR" ]]; then
  echo "No workstation configuration backups were found." >&2
  exit 1
fi

if [[ "$requested" == "latest" ]]; then
  shopt -s nullglob
  backups=("$BACKUPS_DIR"/*)
  shopt -u nullglob
  if (( ${#backups[@]} == 0 )); then
    echo "No workstation configuration backups were found." >&2
    exit 1
  fi
  backup="${backups[${#backups[@]}-1]}"
else
  backup="$requested"
fi

if [[ ! -d "$backup" ]]; then
  echo "Backup directory does not exist: $backup" >&2
  exit 1
fi

rsync_bin="/usr/bin/rsync"
if command -v brew >/dev/null 2>&1; then
  brew_rsync_prefix="$(brew --prefix rsync 2>/dev/null || true)"
  if [[ -n "$brew_rsync_prefix" && -x "$brew_rsync_prefix/bin/rsync" ]]; then
    rsync_bin="$brew_rsync_prefix/bin/rsync"
  fi
fi

cat <<EOF
This will copy configuration from:
  $backup
back into:
  $HOME
It will not uninstall packages or delete files created after the backup.
EOF
printf "Type RESTORE to continue: "
read -r confirmation
if [[ "$confirmation" != "RESTORE" ]]; then
  echo "Restore cancelled."
  exit 0
fi

"$rsync_bin" -a "$backup/" "$HOME/"
echo "Backup restored. Open a new terminal before testing shell configuration."
