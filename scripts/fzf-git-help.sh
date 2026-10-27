#!/bin/bash

# Displays fzf-git keybinding reference table
# alias: fzf-git-help or fgh

cat << 'EOF'
╭─────────────────────────────────────────╮
│           fzf-git  keybindings          │
│         prefix: Super+g  then...        │
├────────┬────────────────────────────────┤
│  Key   │  Widget                        │
├────────┼────────────────────────────────┤
│  f     │  📁  Files                     │
│  b     │  🌲  Branches                  │
│  t     │  📛  Tags                      │
│  r     │  📡  Remotes                   │
│  h     │  🍡  Commit Hashes             │
│  s     │  🥡  Stashes                   │
│  l     │  📒  Reflogs                   │
│  e     │  ☘️   Each Ref                  │
│  w     │  🌴  Worktrees                 │
├────────┴────────────────────────────────┤
│  Inside the picker:                     │
│  Enter    → open in Neovim              │
│  Tab      → multi-select                │
│  Ctrl+O   → open in browser            │
│  Alt+E    → open in $EDITOR            │
│  Ctrl+/   → toggle preview size        │
╰─────────────────────────────────────────╯
EOF
