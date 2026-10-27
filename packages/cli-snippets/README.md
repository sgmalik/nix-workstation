# cli-snippets

A local command-history browser for zsh and bash. It enriches shell history with the directory where each command ran, then makes commands searchable through `fzf` or the built-in TUI.

## Install

```sh
make install
source ~/.zshrc
```

`make install` builds the ARM64/macOS binary, copies it to `~/scripts/cli-snippets`, and writes an idempotent marked block to `~/.zshrc`. In WezTerm, press leader+s to open the fzf picker; choosing a command fills your prompt without executing it.

## Commands

- `cli-snippets` — interactive browser (`/` search, `j/k` move, `t` tag, `y` copy, `x` run)
- `cli-snippets fzf-list` — emit entries for fzf
- `cli-snippets list` — print the combined history
- `cli-snippets tag '<command>'` — toggle a tag
- `cli-snippets install` — install/update the zsh hook

Records are stored locally in `~/.cli-snippets-enriched.jsonl`; tags are in `~/.cli-snippets-tags.json`.

## Verify

```sh
make test
cli-snippets append --cmd 'echo hello' --cwd "$PWD"
cli-snippets fzf-list | fzf --delimiter $'\t' --with-nth 1
```
