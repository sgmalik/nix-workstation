#!/bin/bash

# Displays all aliases and shell functions with descriptions
# alias: help

cat << 'EOF'
╭──────────────────────────────────────────────────────────╮
│                     shell  aliases                       │
╰──────────────────────────────────────────────────────────╯

  GENERAL
  ───────────────────────────────────────────────────────
  n             Open Neovim
  c             Clear terminal
  e             Exit shell
  pip / pip3    Run python -m pip

  FILES & NAVIGATION
  ───────────────────────────────────────────────────────
  ls            eza with icons, long format, no user col
  spf           Superfile file manager (cd on exit)
  nfind         Fuzzy find files via zoxide+fd → Neovim
  nrecent       Browse Neovim recent files (oldfiles) → Neovim

  GIT
  ───────────────────────────────────────────────────────
  fgh           Show fzf-git keybinding reference table
  wzk           Show WezTerm keybinding reference table
  ybk           Show Yabai keybinding reference table
  diff-review   Run pi diff review against a ref
                Usage: diff-review [ref]  (default: HEAD)
                e.g.   diff-review main > feedback.txt

  TOOLS
  ───────────────────────────────────────────────────────
  tmux          Tmux with ~/.config/tmux/tmux.conf
  opentrace     Open trace tool (/opt/homebrew/bin/trace)

╭──────────────────────────────────────────────────────────╮
│                   keybinding scripts                     │
╰──────────────────────────────────────────────────────────╯

  fgh           fzf-git widget reference  (run for details)
  wzk           wezterm keybindings         (run for details)
  ybk           yabai keybindings           (run for details)

╭──────────────────────────────────────────────────────────╮
│                      fzf  builtins                       │
╰──────────────────────────────────────────────────────────╯

  Ctrl+T        Fuzzy find files (bat preview)
  Alt+C         Fuzzy cd into directory (eza tree preview)
  Ctrl+R        Fuzzy search shell history

EOF
