# nix-workstation

Reproducible Apple Silicon macOS workstation configuration for a clean work laptop.

The repository uses:

- **Nix** for pinned CLI tools and language runtimes
- **nix-darwin** for macOS services and Homebrew declarations
- **Home Manager** for shell configuration, dotfiles, scripts, and user packages
- **An opt-in Homebrew cask script** for applications not provisioned by IT

## What it manages

### Terminal and development workflow

Zsh, Oh My Zsh, Neovim, tmux, WezTerm configuration, yabai, skhd, Karabiner configuration, fzf, zoxide, lazygit, Go, Node.js 22, Python, Bun, uv, pipx, Yarn, CMake, clang-format, sqlc, golangci-lint, gopls, Ruff, pre-commit, shellcheck, and tracked helper scripts.

Rust, Java, PHP, Dart, databases, Redis, and Ollama are intentionally excluded.

### Writing

MacTeX, Quarto, Pandoc, and Typst.

### Applications

Docker Desktop, Dropzone, WezTerm, Raycast, Karabiner-Elements/EventViewer, Claude Code, and MacTeX are tracked as requirements. They are not installed during nix-darwin activation. IT can provision them, or an explicit optional script can install missing casks when company policy permits.

### AI workflow

Claude Code, Pi, Herdr, and curated Pi/Herdr configuration. Authentication and session history are not stored here.

## Transfer model

The private personal GitHub repository remains the source of truth. The work Mac does not need access to that repository, a personal GitHub account, or GitHub Enterprise during initial setup.

The work Mac receives a clean ZIP snapshot. It generates its own `host.nix` username value and `flake.lock`, then records a content hash of exactly what was built. No branch or Git commit is required on the work Mac.

Before transferring personal configuration to a managed device or work email, confirm that company policy permits it.

## Create the transfer ZIP on the source Mac

From the clean repository checkout:

```bash
./scripts/create-transfer-archive.sh
```

This creates a timestamped archive on the Desktop and prints its SHA-256 checksum. The archive is generated from committed files only and excludes `.git`, credentials, sessions, logs, caches, `node_modules`, and build state.

Send that ZIP to the work account using an approved transfer method.

## Set up the new work Mac

All commands below run on the **new Mac**, not the source Mac.

### 1. Extract the archive

Extract the ZIP so the folder is available at a convenient location, then enter it:

```bash
cd ~/Downloads/nix-workstation
```

Moving the extracted folder is fine before preparation. Do not move or edit it between successful preparation and activation.

### 2. Prepare and build without activation

```bash
./prepare.sh
```

If ZIP extraction removed executable permissions, use:

```bash
bash ./prepare.sh
```

A completely fresh Apple Silicon Mac is supported. Preparation:

1. Starts Apple Command Line Tools installation if needed, then asks to be rerun.
2. Detects the current macOS username and offers to update `host.nix`.
3. Installs Homebrew if it is missing.
4. Installs Nix if it is missing.
5. Generates `flake.lock` locally.
6. Evaluates and builds the complete configuration without activating it.
7. Copies the exact prepared source into the immutable Nix store and records its build result and SHA-256 hash under `~/.local/state/nix-workstation`.

Preparation does not activate nix-darwin, replace active dotfiles, install GUI casks, or start configured services. `bootstrap.sh` is a compatibility wrapper for the same preparation-only process.

The work Mac does not need to commit or push `host.nix` or `flake.lock`. If any file in the extracted folder changes after preparation, `activate.sh` refuses to proceed until `prepare.sh` successfully builds and hashes the new contents again.

The Mac still needs outbound network access to public Nix, Homebrew, npm, and Go package sources. Ask IT if those endpoints are restricted.

### 3. Audit applications for IT

```bash
./scripts/provision-apps.sh
```

This is audit-only: it reports which required applications are present or missing without installing or modifying anything. Give the missing list to IT and run the audit again after provisioning.

Only if IT explicitly permits Homebrew cask installation, use:

```bash
./scripts/provision-apps.sh --install-missing
```

This requires typing `INSTALL` before downloading anything. nix-darwin activation never installs these GUI casks.

### 4. Review before activation

- Read [`docs/manual-steps.md`](docs/manual-steps.md).
- Confirm corporate policy permits the requested applications and tooling.
- Decide whether yabai's Scripting Addition is permitted. Disable it in `darwin/default.nix` if SIP changes are prohibited, then rerun `prepare.sh`.
- Confirm preparation completed successfully.

### 5. Activate explicitly

```bash
./activate.sh
```

If necessary, use `bash ./activate.sh`.

Activation recalculates the extracted folder's content hash and refuses to continue if it differs from the prepared build. The actual activation runs from the immutable Nix-store snapshot created during preparation, so later filesystem changes cannot alter the configuration being activated. The script explains the impact and requires typing `ACTIVATE`.

Before nix-darwin activation begins, existing mutable Karabiner, Herdr, and Pi configuration is backed up once to:

```text
~/.nix-workstation-backup
```

Activation installs command-line packages and configuration, the Herdr formula, Pi and its dependencies, and `cli-snippets`. GUI applications remain separate.

### 6. Finish manual setup

Open a new terminal and follow [`docs/manual-steps.md`](docs/manual-steps.md) for macOS permissions, application authentication, and eventual Git identity configuration.

## Ongoing maintenance

Apply an unchanged archive's configuration again with:

```bash
./scripts/rebuild.sh
```

Run a workstation health check with:

```bash
./scripts/health-check.sh
```

The personal private repository remains authoritative. Future configuration updates should be committed there and delivered as a new clean ZIP. `scripts/update.sh` is intended for source-repository maintenance, not routine use from an unversioned work ZIP.

## Git identity

No Git name or email is declared. Configure the enterprise identity only after the work account is provisioned:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@company.example"
```

## Secrets and mutable state

The repository excludes API keys, OAuth tokens, credentials, `.env` files, browser profiles, Docker data, databases, logs, caches, and AI chat/session history.

Pi, Herdr, Claude Code, Docker, Raycast, and other services must be authenticated separately. See [`docs/manual-steps.md`](docs/manual-steps.md) for permissions and yabai details.
