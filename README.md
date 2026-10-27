# nix-workstation

Reproducible Apple Silicon macOS workstation configuration for a clean work or personal laptop.

The repository uses:

- **Nix** for pinned CLI tools and language runtimes
- **nix-darwin** for macOS services and Homebrew declarations
- **Home Manager** for shell configuration, dotfiles, scripts, and user packages
- **Homebrew casks** for GUI applications and tools that need native installers

## What it installs

### Terminal workflow

Zsh, Oh My Zsh, Neovim, tmux, WezTerm, yabai, skhd, Karabiner-Elements, fzf, zoxide, lazygit, bat, eza, fd, ripgrep, and the tracked helper scripts.

### Development

Go, Node.js 22, Python, Bun, uv, pipx, Yarn, CMake, clang-format, Docker Desktop, sqlc, golangci-lint, gopls, Ruff, pre-commit, shellcheck, and related utilities.

Rust, Java, PHP, Dart, databases, Redis, and Ollama are intentionally excluded.

### Writing

MacTeX, Quarto, Pandoc, and Typst.

### Applications

Docker Desktop, Dropzone, WezTerm, Raycast, Karabiner-Elements/EventViewer, and Claude Code.

### AI workflow

Claude Code, Pi, Herdr, and the curated Pi/Herdr configuration. Authentication and session history are not stored here.

## Bootstrap a fresh Mac

Sign in to the personal GitHub account, then:

```bash
git clone https://github.com/sgmalik/nix-workstation.git ~/nix-workstation
cd ~/nix-workstation
./bootstrap.sh
```

The profile currently expects:

- Apple Silicon macOS
- macOS username `suryamalik`

If the new account has a different username, change `username` in `host.nix` before running the script.

The bootstrap installs Apple's Command Line Tools, Homebrew, Nix, the declarative system configuration, Pi, Pi's extension dependencies, and `cli-snippets`.

The first successful bootstrap creates `flake.lock`. Commit that file immediately so later machines receive the same pinned Nix inputs.

## Daily use

Apply configuration changes:

```bash
./scripts/rebuild.sh
```

Update pinned Nix inputs and build without activating:

```bash
./scripts/update.sh
```

Run a workstation smoke test:

```bash
./scripts/health-check.sh
```

## Git identity

This repository intentionally does not declare `user.name` or `user.email`. Configure the correct identity on each machine:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

Use Git conditional includes later if work and personal repositories need different identities.

## Secrets and mutable state

The repository excludes API keys, OAuth tokens, credentials, `.env` files, browser profiles, Docker data, databases, logs, caches, and AI chat/session history.

Pi, Herdr, GitHub, Claude Code, Docker, Raycast, and other services must be authenticated after bootstrap.

See [`docs/manual-steps.md`](docs/manual-steps.md) for required macOS permissions and yabai details.
