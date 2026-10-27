# nix-workstation

Reproducible, Homebrew-based Apple Silicon macOS workstation setup for a managed work laptop. It does **not** use Nix, nix-darwin, `/nix`, hidden build users, or a Nix daemon.

## Reproducibility model

- `Brewfile` declares the Homebrew command-line package inventory; setup separately declares pinned Pi and Yarn versions plus vendored `cli-snippets`.
- `brew bundle --no-upgrade` makes repeat runs idempotent without upgrading existing tools.
- Pi and extension dependencies use committed npm lockfiles; Pi and Yarn are installed at declared versions.
- `cli-snippets` is built from the vendored Go source.
- Dotfiles and scripts are copied deterministically from this repository, with timestamped backups.
- Installed formula/tool versions are recorded under `~/.local/state/nix-workstation/` for auditing and support.
- Claude Code is explicitly installed as a native command-line Homebrew cask; GUI/native applications are audited separately for IT.

Homebrew is a rolling-release package manager and does not provide a Brewfile lock file. A fresh setup reproduces the same declared toolset and configuration, but may receive newer formula versions than an earlier setup. Run `scripts/update.sh` only when intentionally accepting upgrades.

## Managed tools

The command-line setup includes Zsh integrations, Neovim, tmux, Git/GitHub CLI, Claude Code, Go, Node.js 22, Python, Bun, uv, pipx, Yarn, CMake, clang-format, sqlc, golangci-lint, gopls, Ruff, pre-commit, shellcheck, Pandoc, Typst, Herdr, yabai, skhd, and the tracked helper scripts.

Rust, Java, PHP, Dart, databases, Redis, and Ollama are intentionally excluded.

GUI/native requirements—Docker Desktop, Dropzone, WezTerm, Raycast, Karabiner-Elements/EventViewer, MacTeX, Quarto, and JetBrains Mono Nerd Font—are not installed by setup. Claude Code is installed automatically as an explicitly requested command-line cask.

## Transfer model

The private personal repository remains the source of truth. The work Mac receives a clean ZIP and needs no access to personal GitHub or GitHub Enterprise during setup.

Confirm company policy permits transferring these configuration files and using Homebrew, third-party taps, npm, and public Go module sources on a managed device. The archive excludes credentials, sessions, logs, caches, and repository history.

## Create the ZIP on the source Mac

From the clean repository checkout:

```bash
./scripts/create-transfer-archive.sh
```

The script creates a timestamped ZIP on the Desktop and prints its SHA-256 checksum. Send it using an approved transfer method.

## Set up the fresh work Mac

All commands below run on the **new work Mac**.

### 1. Extract the ZIP

Extract it and enter the folder, for example:

```bash
cd ~/Downloads/nix-workstation
```

### 2. Run command-line setup

```bash
bash ./setup.sh
```

On a completely fresh Apple Silicon Mac, setup:

1. Starts Apple's Command Line Tools installer if necessary and asks you to rerun afterward.
2. Installs Homebrew using its official installer if missing.
3. Shows the impact and requires typing `SETUP`.
4. Installs the declared command-line formulae plus the Claude Code CLI cask without upgrading existing packages.
5. Backs up existing managed files under `~/.local/state/nix-workstation/backups/`.
6. Deploys Zsh, Neovim, tmux, WezTerm, yabai, skhd, Karabiner, Herdr, Pi, and helper-script configuration.
7. Installs Pi 1.3.0, Yarn 1.22.22, locked Pi extension dependencies, and `cli-snippets`.
8. Runs a health check.

`bootstrap.sh` is an alias for the same setup. Setup does not install GUI applications, start yabai/skhd, change SIP, or grant macOS permissions. It still deploys the Karabiner configuration in preparation for IT provisioning. Deployment overwrites tracked files but does not delete additional local files from managed directories.

The Mac needs outbound access to Homebrew, the declared third-party taps, npm, and public Go module sources. The official Homebrew installer is fetched from Homebrew's current installer endpoint; confirm this supply-chain model and those endpoints with IT before typing `SETUP`.

### 3. Audit applications for IT

```bash
bash ./scripts/provision-apps.sh
```

This script is strictly audit-only. It prints which requested applications are present or missing and never downloads, installs, upgrades, or removes anything. Give the missing list to IT and rerun the audit after provisioning.

### 4. Review permissions and services

Read [`docs/manual-steps.md`](docs/manual-steps.md). In particular, confirm company policy before enabling yabai, skhd, or Karabiner. No script changes SIP or loads yabai's Scripting Addition.

After IT approval and required permissions, inspect service status:

```bash
bash ./scripts/services.sh status
```

Start services explicitly only when ready:

```bash
bash ./scripts/services.sh start
```

Starting requires typing `SERVICES`.

### 5. Finish account setup

Authenticate approved applications and configure the enterprise Git identity only after access is provisioned:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@company.example"
```

No Git identity or credential is stored in this repository.

## Ongoing maintenance

Reapply the declared package inventory and tracked configuration without upgrading installed formulae:

```bash
bash ./scripts/rebuild.sh
```

Restore the most recent pre-deployment configuration backup if needed:

```bash
bash ./scripts/restore-backup.sh
```

Restoration requires typing `RESTORE`; it restores files but does not uninstall packages or remove newly created files.

Run checks:

```bash
bash ./scripts/health-check.sh
bash ./scripts/provision-apps.sh
bash ./scripts/services.sh status
```

Intentionally update Homebrew formulae:

```bash
bash ./scripts/update.sh
```

The update script explains the rolling-release impact and requires typing `UPDATE`. Claude Code is the only cask included in Homebrew automation; GUI applications remain outside it.

Future source-of-truth changes should be committed in the private personal repository and delivered as a new clean ZIP.

## Secrets and mutable state

The repository excludes API keys, OAuth tokens, credentials, `.env` files, browser profiles, Docker data, databases, logs, caches, and AI chat/session history. Deployment preserves Pi authentication and runtime state that already exists on the work Mac.
