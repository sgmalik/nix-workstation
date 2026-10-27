#!/usr/bin/env bash
set -euo pipefail

command_name="${1:-status}"
services=(yabai skhd)

if ! command -v brew >/dev/null 2>&1; then
  echo "Homebrew is unavailable. Run setup.sh first." >&2
  exit 1
fi

case "$command_name" in
  status)
    services_output="$(brew services list)"
    for service in "${services[@]}"; do
      line="$(printf '%s\n' "$services_output" | grep -E "^${service}[[:space:]]" || true)"
      [[ -n "$line" ]] && echo "$line" || echo "$service unavailable"
    done
    ;;
  start|restart|stop)
    cat <<EOF
This will $command_name yabai and skhd user services.
It does not install/load yabai's Scripting Addition or change SIP.
Confirm company policy before changing service state.
EOF
    printf "Type SERVICES to continue: "
    read -r confirmation
    if [[ "$confirmation" != "SERVICES" ]]; then
      echo "No services were changed."
      exit 0
    fi
    for service in "${services[@]}"; do
      brew services "$command_name" "$service"
    done
    ;;
  *)
    echo "Usage: $0 [status|start|restart|stop]" >&2
    exit 2
    ;;
esac
