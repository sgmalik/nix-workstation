# nix-workstation

Reproducible Apple Silicon macOS workstation configuration for a clean work or personal laptop.

The repository uses:

- **Nix** for pinned CLI tools and language runtimes
- **nix-darwin** for macOS services and Homebrew declarations
- **Home Manager** for shell configuration, dotfiles, scripts, and user packages
- **An opt-in Homebrew cask script** for GUI applications not provisioned by IT

## What it installs

### Terminal workflow

Zsh, Oh My Zsh, Neovim, tmux, WezTerm, yabai, skhd, Karabiner-Elements, fzf, zoxide, lazygit, bat, eza, fd, ripgrep, and the tracked helper scripts.

### Development

Go, Node.js 22, Python, Bun, uv, pipx, Yarn, CMake, clang-format, Docker Desktop, sqlc, golangci-lint, gopls, Ruff, pre-commit, shellcheck, and related utilities.

Rust, Java, PHP, Dart, databases, Redis, and Ollama are intentionally excluded.

### Writing

MacTeX, Quarto, Pandoc, and Typst.

### Applications

Docker Desktop, Dropzone, WezTerm, Raycast, Karabiner-Elements/EventViewer, Claude Code, and MacTeX are tracked as workstation requirements. They are not installed during nix-darwin activation; IT can provision them first, or they can be installed later with the explicit application script.

### AI workflow

Claude Code, Pi, Herdr, and the curated Pi/Herdr configuration. Authentication and session history are not stored here.

## Where to run these instructions

All installation, build, and activation commands below are for the **new Mac**. Do not run them on the source Mac. The repository has already been assembled and pushed from the source Mac; it does not need Nix installed or its active configuration changed.

## Set up the new Mac

### 1. Clone and configure the host

Sign in to the personal GitHub account, then clone the private repository:

```bash
git clone https://github.com/sgmalik/nix-workstation.git ~/nix-workstation
cd ~/nix-workstation
```

The profile requires Apple Silicon macOS. On the first preparation, the script compares `host.nix` with the logged-in macOS username. If they differ, it offers to update `host.nix` automatically before installing Homebrew or Nix. No manual username edit is required.

### 2. Prepare and build without activation

```bash
./prepare.sh
```

Preparation may install Apple's Command Line Tools, Homebrew, and Nix. A completely fresh Mac is supported; Homebrew does not need to be installed beforehand. Preparation then:

1. Detects the current macOS username and offers to update `host.nix` when needed.
2. Generates `flake.lock` if it is missing.
3. Evaluates the flake.
4. Builds the complete nix-darwin system configuration.
5. Stops without activating nix-darwin, replacing dotfiles, installing declared casks, or starting services.

`./bootstrap.sh` is a compatibility wrapper for this same non-activating preparation step.

The first preparation creates `flake.lock` and may update `host.nix`, so the repository will be dirty. Inspect and pin both machine settings and dependencies:

```bash
git status
git add flake.lock host.nix
git commit -m "Configure host and pin Nix inputs"
git push
```

Then run preparation once more:

```bash
./prepare.sh
```

With a clean repository, this second build records the exact commit that may be activated. `activate.sh` refuses to continue if tracked or untracked source changes appear afterward, if `HEAD` changes, or if the prepared build is missing. The activation utility is also taken from the pinned nix-darwin input rather than fetched from an unpinned URL.

Building can consume time and disk space, but it does not make the proposed nix-darwin configuration active.

### 3. Audit applications for IT

Run the application audit on the new Mac:

```bash
./scripts/provision-apps.sh
```

Audit mode only reports which required applications are present or missing. It does not install or modify anything. Give the missing list to IT, allow them to provision the applications, and run the audit again.

If IT explicitly permits installing missing applications through Homebrew, use the separate opt-in mode:

```bash
./scripts/provision-apps.sh --install-missing
```

This mode shows the missing casks and requires typing `INSTALL` before downloading anything. nix-darwin activation never installs these GUI casks.

### 4. Review before activation

Before proceeding:

- Read [`docs/manual-steps.md`](docs/manual-steps.md).
- Confirm corporate policy permits Docker Desktop, Karabiner-Elements, yabai, Raycast, Dropzone, and MacTeX.
- Decide whether yabai's Scripting Addition is permitted. Disable it in `darwin/default.nix` if SIP changes are prohibited.
- Confirm `flake.lock` was committed and the second clean preparation completed successfully.

### 5. Activate explicitly

Only when ready to change the new Mac's active configuration:

```bash
./activate.sh
```

The script explains the impact and requires typing `ACTIVATE`. It then activates nix-darwin/Home Manager, installs the Herdr Homebrew formula, installs Pi and its dependencies, builds `cli-snippets`, and runs a health check. GUI applications remain separate.

Before nix-darwin activation begins, existing mutable Karabiner, Herdr, and Pi configuration is backed up once to:

```text
~/.nix-workstation-backup
```

### 6. Finish manual setup

Open a new terminal and follow [`docs/manual-steps.md`](docs/manual-steps.md) to grant macOS permissions, authenticate applications, and configure Git identity. These security-sensitive steps are intentionally not automated.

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
