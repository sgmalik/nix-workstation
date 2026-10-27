#!/bin/bash

# Displays yabai keybinding reference table
# alias: ybk

cat << 'EOF'
╭────────────────────────────────────────────────────╮
│               yabai  keybindings                   │
│  Super = held left Cmd  (Cmd+Ctrl+Opt via Karabiner)│
├────────────────────┬───────────────────────────────┤
│  Keys              │  Action                       │
├────────────────────┼───────────────────────────────┤
│  FOCUS                                             │
├────────────────────┼───────────────────────────────┤
│  Super + m         │  →   Focus window east        │
│  Super + Shift + m │  ←   Focus window west        │
│  Super + Shift + ↑ │  ↑   Focus window north       │
│  Super + Shift + ↓ │  ↓   Focus window south       │
├────────────────────┼───────────────────────────────┤
│  SWAP                                              │
├────────────────────┼───────────────────────────────┤
│  Super + ←         │  ←   Swap window west         │
│  Super + →         │  →   Swap window east         │
│  Super + ↑         │  ↑   Swap window north        │
│  Super + ↓         │  ↓   Swap window south        │
│  Super + j         │  ↓   Swap with next window    │
│  Super + k         │  ↑   Swap with prev window    │
├────────────────────┼───────────────────────────────┤
│  RESIZE                                            │
├────────────────────┼───────────────────────────────┤
│  Super + h         │  ◀   Shrink width             │
│  Super + l         │  ▶   Grow width               │
│  Super + Shift + k │  ▲   Shrink height            │
│  Super + Shift + j │  ▼   Grow height              │
├────────────────────┼───────────────────────────────┤
│  DISPLAYS                                          │
├────────────────────┼───────────────────────────────┤
│  Super + b         │  ⇥   Focus next display       │
│  Super + n         │  ⇤   Focus prev display       │
│  Super + v         │  →🖥  Move window to next disp │
│  Super + c         │  ←🖥  Move window to prev disp │
├────────────────────┼───────────────────────────────┤
│  WINDOW                                            │
├────────────────────┼───────────────────────────────┤
│  Super + s         │  ⇄   Toggle split type        │
│  Super + f         │  ⛶   Toggle fullscreen        │
│  Super + z         │  _   Minimize window          │
│  Super + q         │  ✖️   Close window             │
├────────────────────┼───────────────────────────────┤
│  LAUNCH                                            │
├────────────────────┼───────────────────────────────┤
│  Super + w         │  🟧  Open WezTerm             │
│  Super + Shift + w │  ⚡  Open Warp                │
╰────────────────────┴───────────────────────────────╯
EOF
