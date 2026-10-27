# wt - git worktree pushd/popd
#
# wt              help + list of in-progress wt's in current repo
# wt start <suf>  create ../<repo>-<suf> on branch <suf>, copy .env, cd in,
#                 run gitnexus analyze on the new worktree
# wt merge        merge wt branch back into origin branch (from origin dir),
#                 deregister gitnexus index, cleanup
# wt abort        delete worktree + branch, deregister gitnexus index,
#                 cd back to origin
#
# State: per-worktree file at $(git rev-parse --git-path wt-origin)
#   origin_dir=<absolute path of source worktree>
#   origin_branch=<branch name in source>
#   suffix=<suffix used to name the wt>

_wt_state_file() {
  git rev-parse --git-path wt-origin 2>/dev/null
}

_wt_load_state() {
  local f
  f=$(_wt_state_file) || return 1
  [[ -f $f ]] || return 1
  origin_dir= origin_branch= suffix= wt_branch=
  while IFS='=' read -r k v; do
    case $k in
      origin_dir)    origin_dir=$v ;;
      origin_branch) origin_branch=$v ;;
      suffix)        suffix=$v ;;
    esac
  done < "$f"
  [[ -n $origin_dir && -n $origin_branch && -n $suffix ]] || return 1
  # Prefer the worktree's current branch (handles post-create renames);
  # fall back to the computed name if detached or unavailable.
  wt_branch=$(git rev-parse --abbrev-ref HEAD 2>/dev/null)
  if [[ -z $wt_branch || $wt_branch == HEAD ]]; then
    wt_branch="${origin_branch}-${suffix}"
  fi
}

_wt_in_repo() {
  git rev-parse --is-inside-work-tree >/dev/null 2>&1
}

_wt_clean() {
  # $1 = dir to check; returns 0 if no modified/staged changes
  # untracked files are ignored (they don't conflict with merges)
  [[ -z $(git -C "$1" status --porcelain --untracked-files=no) ]]
}

_wt_confirm() {
  # $1 = prompt; returns 0 on yes
  local reply
  print -n -- "$1 [y/N] "
  if ! read -q reply; then
    print
    print -- "aborted"
    return 1
  fi
  print
  return 0
}

_wt_help() {
  cat <<'EOF'
wt - git worktree pushd/popd
  wt              help + active wt's
  wt start <suf>  fork worktree on <branch>-<suf>, cd in
  wt merge        merge wt back to origin, cleanup
  wt abort        discard wt, cleanup
EOF
}

_wt_status() {
  _wt_in_repo || { _wt_help; return 0; }

  # If inside a managed worktree, show context + relevant commands
  local origin_dir origin_branch suffix wt_branch
  if _wt_load_state; then
    local cur_wt_dir
    cur_wt_dir=$(git rev-parse --show-toplevel)
    print -- "On worktree $suffix (branch $wt_branch) at ${cur_wt_dir/#$HOME/~}"
    print -- "  started from branch $origin_branch at ${origin_dir/#$HOME/~}"
    print -- ""
    print -- "  wt merge   merge wt back to origin, cleanup"
    print -- "  wt abort   discard wt, cleanup"
  else
    _wt_help
  fi

  # collect wt-managed worktrees
  local cur_top
  cur_top=$(git rev-parse --show-toplevel 2>/dev/null)

  local -a entries
  local wt_dir="" line
  while IFS= read -r line; do
    case $line in
      "worktree "*) wt_dir=${line#worktree } ;;
      "") [[ -n $wt_dir ]] && entries+="$wt_dir"; wt_dir="" ;;
    esac
  done < <(git worktree list --porcelain 2>/dev/null)
  [[ -n $wt_dir ]] && entries+="$wt_dir"

  local -a managed
  local d sf
  for d in $entries; do
    sf=$(git -C "$d" rev-parse --git-path wt-origin 2>/dev/null)
    [[ -n $sf && -f $sf ]] && managed+="$d"
  done

  print -- ""
  if (( ${#managed} == 0 )); then
    print -- "in-progress wt's: (none)"
    return 0
  fi

  # collect (suf, mark, path) and find max suffix width
  local -a sufs marks paths
  local maxw=0
  for d in $managed; do
    sf=$(git -C "$d" rev-parse --git-path wt-origin 2>/dev/null)
    local suf="" k="" v=""
    while IFS='=' read -r k v; do
      [[ $k == suffix ]] && suf=$v
    done < "$sf"
    local mark=" "
    [[ $d == $cur_top ]] && mark="*"
    sufs+="$suf"; marks+="$mark"; paths+="${d/#$HOME/~}"
    (( ${#suf} > maxw )) && maxw=${#suf}
  done

  # build sorted rows: "<suf>\t<formatted line>"
  local -a rows i
  for (( i=1; i<=${#sufs}; i++ )); do
    rows+="${sufs[i]}   $(printf '  %s %-*s  @%s' "${marks[i]}" "$maxw" "${sufs[i]}" "${paths[i]}")"
  done
  print -- "in-progress wt's (* = current):"
  print -l -- ${(o)rows} | cut -f2-
}

_wt_gn_analyze() {
  # $1 = dir to analyze; non-fatal
  command -v gitnexus >/dev/null 2>&1 || return 0
  print -- "running: gitnexus analyze $1"
  gitnexus analyze "$1" || print -u2 "wt: gitnexus analyze failed (non-fatal)"
}

_wt_gn_remove() {
  # $1 = absolute path of worktree to deregister; non-fatal, idempotent
  command -v gitnexus >/dev/null 2>&1 || return 0
  print -- "running: gitnexus remove --force $1"
  gitnexus remove --force "$1" 2>/dev/null || true
}

_wt_start() {
  local sfx=$1
  if [[ -z $sfx ]]; then
    print -u2 "wt start: suffix required"
    return 2
  fi
  if ! _wt_in_repo; then
    print -u2 "wt start: not in a git repo"
    return 1
  fi

  local top branch repo new_dir
  top=$(git rev-parse --show-toplevel)
  branch=$(git rev-parse --abbrev-ref HEAD)
  repo=${top:t}
  new_dir=${top:h}/${repo}-${sfx}
  local new_branch="${branch}-${sfx}"

  if [[ -e $new_dir ]]; then
    print -u2 "wt start: $new_dir already exists"
    return 1
  fi
  if git -C "$top" show-ref --verify --quiet "refs/heads/$new_branch"; then
    print -u2 "wt start: branch '$new_branch' already exists"
    return 1
  fi

  print -- "will:"
  print -- "  create worktree at $new_dir"
  print -- "  on new branch '$new_branch' (from $branch @ $(git -C "$top" rev-parse --short HEAD))"
  [[ -f $top/.env ]] && print -- "  copy .env from $top"
  print -- "  cd into $new_dir"
  _wt_confirm "proceed?" || return 1

  git -C "$top" worktree add "$new_dir" -b "$new_branch" || return $?

  if [[ -f $top/.env ]]; then
    cp "$top/.env" "$new_dir/.env"
    print -- "copied .env"
  fi

  local state_file
  state_file=$(git -C "$new_dir" rev-parse --git-path wt-origin)
  {
    print -- "origin_dir=$top"
    print -- "origin_branch=$branch"
    print -- "suffix=$sfx"
  } > "$state_file"

  # cd without firing chpwd hooks (e.g. auto-ls)
  () { local -a chpwd_functions=(); cd "$new_dir"; } || return $?
  print -- "→ $new_dir (branch $new_branch, from $branch)"
  _wt_gn_analyze "$new_dir"
}

_wt_merge() {
  local origin_dir origin_branch suffix wt_branch
  if ! _wt_load_state; then
    print -u2 "wt merge: not in a wt-managed worktree"
    return 1
  fi

  local wt_dir
  wt_dir=$(git rev-parse --show-toplevel)

  if ! _wt_clean "$wt_dir"; then
    print -u2 "wt merge: worktree has uncommitted changes"
    git -C "$wt_dir" status --short >&2
    return 1
  fi
  if ! _wt_clean "$origin_dir"; then
    print -u2 "wt merge: origin ($origin_dir) has uncommitted changes"
    git -C "$origin_dir" status --short >&2
    return 1
  fi

  local cur_origin_branch
  cur_origin_branch=$(git -C "$origin_dir" rev-parse --abbrev-ref HEAD)
  if [[ $cur_origin_branch != $origin_branch ]]; then
    print -u2 "wt merge: origin is on '$cur_origin_branch', expected '$origin_branch'"
    return 1
  fi

  local wt_sha origin_sha ahead behind
  wt_sha=$(git -C "$wt_dir" rev-parse --short HEAD)
  origin_sha=$(git -C "$origin_dir" rev-parse --short HEAD)
  read -r ahead behind < <(git -C "$origin_dir" rev-list --left-right --count "${origin_branch}...${wt_branch}")

  print -- "will:"
  print -- "  merge branch '$wt_branch' (@ $wt_sha) into '$origin_branch' (@ $origin_sha)"
  print -- "    in $origin_dir, --no-ff merge commit"
  print -- "    $wt_branch is $behind commits ahead of $origin_branch"
  [[ $ahead -gt 0 ]] && print -- "    $origin_branch has $ahead commits not in $wt_branch (will create merge commit)"
  print -- "  remove worktree $wt_dir"
  print -- "  delete branch '$wt_branch'"
  print -- "  cd back to $origin_dir"
  _wt_confirm "proceed?" || return 1

  print -- "merging $wt_branch into $origin_branch (in $origin_dir)"
  if ! git -C "$origin_dir" merge --no-ff -m "Merge $wt_branch into $origin_branch" "$wt_branch"; then
    print -u2 "wt merge: merge failed; resolve in $origin_dir then re-run cleanup with 'wt abort' from there if needed"
    return 1
  fi

  () { local -a chpwd_functions=(); cd "$origin_dir"; } || return $?
  _wt_gn_remove "$wt_dir"
  git worktree remove "$wt_dir" || return $?
  git branch -d "$wt_branch" || return $?
  print -- "← $origin_dir (merged & cleaned $wt_branch)"
}

_wt_abort() {
  local origin_dir origin_branch suffix wt_branch
  if ! _wt_load_state; then
    print -u2 "wt abort: not in a wt-managed worktree"
    return 1
  fi

  local wt_dir wt_sha
  wt_dir=$(git rev-parse --show-toplevel)
  wt_sha=$(git -C "$wt_dir" rev-parse --short HEAD 2>/dev/null)

  local dirty=""
  _wt_clean "$wt_dir" || dirty=" (UNCOMMITTED CHANGES WILL BE LOST)"

  print -- "will:"
  print -- "  force-remove worktree $wt_dir (@ $wt_sha)$dirty"
  print -- "  force-delete branch '$wt_branch' (any unmerged commits will be lost)"
  print -- "  cd back to $origin_dir"
  _wt_confirm "proceed?" || return 1

  () { local -a chpwd_functions=(); cd "$origin_dir"; } || return $?
  _wt_gn_remove "$wt_dir"
  git worktree remove --force "$wt_dir" || return $?
  git branch -D "$wt_branch" || return $?
  print -- "← $origin_dir (discarded $wt_branch)"
}

wt() {
  case ${1:-} in
    "")        _wt_status ;;
    start)     shift; _wt_start "$@" ;;
    merge)     _wt_merge ;;
    abort)     _wt_abort ;;
    -h|--help|help) _wt_help ;;
    *)         print -u2 "wt: unknown subcommand '$1'"; _wt_help; return 2 ;;
  esac
}
