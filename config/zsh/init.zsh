DISABLE_AUTO_TITLE="true"
export DISABLE_AUTO_TITLE
ENABLE_CORRECTION="true"
COMPLETION_WAITING_DOTS="true"
HIST_STAMPS="mm/dd/yyyy"

precmd() { }
preexec() { }

if [[ -n $SSH_CONNECTION ]]; then
  export EDITOR='vim'
else
  export EDITOR='nvim'
fi

export XDG_CONFIG_HOME="$HOME/.config"
export FZF_DEFAULT_COMMAND="fd --hidden --strip-cwd-prefix --exclude .git"
export FZF_CTRL_T_COMMAND="$FZF_DEFAULT_COMMAND"
export FZF_ALT_C_COMMAND="fd --type=d --hidden --strip-cwd-prefix --exclude .git"
export FZF_DEFAULT_OPTS="--height 50% --layout=default --border --color=hl:#2dd4bf"
export FZF_CTRL_T_OPTS="--preview 'bat --color=always -n --line-range :500 {}'"
export FZF_ALT_C_OPTS="--preview 'eza --icons=always --tree --color=always {} | head -200'"

if [[ -f "$HOME/scripts/fzf-git.sh" ]]; then
  source "$HOME/scripts/fzf-git.sh"
  _fzf_git_fzf() {
    fzf --layout=reverse --multi --height=80% --min-height=20 --border \
      --border-label-pos=2 \
      --color='header:italic:underline,label:blue' \
      --preview-window='right,50%,border-left' \
      --bind='ctrl-/:change-preview-window(down,50%,border-top|hidden|)' "$@"
  }
fi

if [[ -f "$HOME/scripts/wt.zsh" ]]; then
  source "$HOME/scripts/wt.zsh"
fi

spf() {
  export SPF_LAST_DIR="$HOME/Library/Application Support/superfile/lastdir"
  command spf "$@"
  [[ ! -f "$SPF_LAST_DIR" ]] || {
    source "$SPF_LAST_DIR"
    rm -f -- "$SPF_LAST_DIR" >/dev/null
  }
}

diff-review() { pi -p --no-session "/diff-review ${1:-HEAD}"; }

_cli_snippets_enrich() {
  command -v cli-snippets >/dev/null 2>&1 || return 0
  local _cmd
  _cmd=$(fc -ln -1 2>/dev/null)
  _cmd="${_cmd#"${_cmd%%[![:space:]]*}"}"
  [[ -z "$_cmd" ]] && return 0
  cli-snippets append --cmd "$_cmd" --cwd "$PWD" >/dev/null 2>&1
}
precmd_functions+=(_cli_snippets_enrich)

_cs_pick() {
  command -v cli-snippets >/dev/null 2>&1 || return 0
  local result
  result=$(cli-snippets fzf-list | fzf --delimiter $'\t' --with-nth 1 --height 50% --layout reverse --border rounded)
  [[ -z "$result" ]] && { zle redisplay; return; }
  BUFFER="${result##*$'\t'}"
  CURSOR=${#BUFFER}
  zle redisplay
}
zle -N _cs_pick
bindkey '\es' _cs_pick

unset PROMPT_COMMAND
