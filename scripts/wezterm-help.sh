#!/bin/bash

# Displays WezTerm keybinding reference table
# alias: wzk

cat << 'EOF'
╭──────────────────────────────────────────────────╮
│            wezterm  keybindings                  │
│   leader: Ctrl+B  (tap left Cmd via Karabiner)   │
├──────────────┬───────────────────────────────────┤
│  Keys        │  Action                           │
├──────────────┼───────────────────────────────────┤
│  TABS                                            │
├──────────────┼───────────────────────────────────┤
│  leader + c  │  🆕  New tab                      │
│  leader + ,  │  ✏️   Rename tab                   │
│  leader + 1-9│  🔢  Jump to tab by number        │
├──────────────┼───────────────────────────────────┤
│  PANES                                           │
├──────────────┼───────────────────────────────────┤
│  leader + |  │  ▐   Split right (horizontal)     │
│  leader + -  │  ▄   Split down  (vertical)       │
│  leader + h  │  ←   Navigate pane left           │
│  leader + j  │  ↓   Navigate pane down           │
│  leader + k  │  ↑   Navigate pane up             │
│  leader + l  │  →   Navigate pane right          │
│  leader + m  │  🔲  Zoom / maximise pane         │
│  leader + x  │  ✖️   Close current pane           │
│  leader + ←  │  ◀   Resize pane left             │
│  leader + →  │  ▶   Resize pane right            │
│  leader + ↑  │  ▲   Resize pane up               │
│  leader + ↓  │  ▼   Resize pane down             │
├──────────────┼───────────────────────────────────┤
│  OTHER                                           │
├──────────────┼───────────────────────────────────┤
│  leader + v  │  👁   Copy mode (vim visual)       │
╰──────────────┴───────────────────────────────────╯
EOF
