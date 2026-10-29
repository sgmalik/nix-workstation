#!/usr/bin/env bash
set -euo pipefail

command_name="${1:-status}"
services=(yabai skhd)

for service in "${services[@]}"; do
  if ! command -v "$service" >/dev/null 2>&1; then
    echo "$service is unavailable. Run setup.sh first." >&2
    exit 1
  fi
done

service_plist() {
  printf '%s/Library/LaunchAgents/com.koekeishiya.%s.plist' "$HOME" "$1"
}

case "$command_name" in
  status)
    for service in "${services[@]}"; do
      plist="$(service_plist "$service")"
      if pgrep -x "$service" >/dev/null 2>&1; then
        printf '  running  %s\n' "$service"
      elif [[ -f "$plist" ]]; then
        printf '  stopped  %s\n' "$service"
      else
        printf '  not installed as a service  %s\n' "$service"
      fi
    done
    if pgrep -x yabai >/dev/null 2>&1; then
      if yabai -m query --spaces >/dev/null 2>&1; then
        echo "  yabai message socket is responding"
      else
        echo "  yabai is running but its message socket did not respond"
      fi
    fi
    ;;
  start|restart|stop)
    cat <<EOF
This will $command_name yabai and skhd user services using their native launchd
service commands. It does not install/load yabai's Scripting Addition or change
SIP. Confirm company policy before changing service state.
EOF
    printf "Type SERVICES to continue: "
    read -r confirmation
    if [[ "$confirmation" != "SERVICES" ]]; then
      echo "No services were changed."
      exit 0
    fi

    for service in "${services[@]}"; do
      plist="$(service_plist "$service")"
      case "$command_name" in
        start)
          if [[ ! -f "$plist" ]]; then
            "$service" --install-service
          fi
          "$service" --start-service
          ;;
        restart)
          if [[ ! -f "$plist" ]]; then
            "$service" --install-service
            "$service" --start-service
          else
            "$service" --restart-service
          fi
          ;;
        stop)
          if [[ -f "$plist" ]]; then
            "$service" --stop-service
          else
            echo "$service has no installed service plist; nothing to stop."
          fi
          ;;
      esac
    done
    ;;
  *)
    echo "Usage: $0 [status|start|restart|stop]" >&2
    exit 2
    ;;
esac
