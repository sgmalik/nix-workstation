# Manual steps on the managed Mac

macOS privacy controls, company approvals, and application authentication cannot be automated safely.

## IT-provisioned applications

Audit without making changes:

```bash
bash ./scripts/provision-apps.sh
```

The audit requests:

- Docker Desktop
- Dropzone
- JetBrains Mono Nerd Font
- Karabiner-Elements and EventViewer
- MacTeX
- Quarto
- Raycast
- WezTerm

The repository contains no installer for these GUI applications. Give missing items to IT. `setup.sh` installs only Claude Code as an explicit command-line Homebrew cask.

## Karabiner-Elements

After IT installs it (the tracked configuration is already deployed):

1. Open Karabiner-Elements once.
2. Approve its system extension if company policy permits.
3. Grant the requested Input Monitoring and Accessibility permissions.
4. Open Karabiner-EventViewer and confirm key events are visible.
5. Verify the imported `Default` profile contains the modifier, yabai, fzf-git, and sysdiagnose rules.

The active JSON is copied from `config/karabiner/karabiner.json`. Automatic backup history and runtime state are not transferred.

## yabai and skhd

The formulae are installed but services are not started automatically. Confirm IT policy and grant Accessibility to yabai, skhd, and the terminal before running:

```bash
bash ./scripts/services.sh start
```

The tracked skhd configuration is currently empty because active window-management bindings live in Karabiner.

The setup does not alter SIP and does not install or load yabai's Scripting Addition. Some advanced yabai operations may therefore be unavailable. Do not change SIP on a managed Mac without explicit IT approval.

## Accounts

Authenticate only after the corresponding application or account is provisioned:

- GitHub Enterprise CLI: `gh auth login --hostname YOUR_ENTERPRISE_HOST`
- Claude Code: `claude`
- Pi: `pi`
- Docker Desktop
- Dropzone
- Raycast

## Git identity

No identity is managed automatically:

```bash
git config --global user.name "Your Name"
git config --global user.email "you@company.example"
```

Use conditional Git includes later if enterprise and personal identities must coexist.

## Homebrew reproducibility

`Brewfile` declares the package set, and normal setup uses `--no-upgrade`. Homebrew does not lock arbitrary historical formula versions. Record installed versions for support with:

```bash
brew list --versions
```

Only run `scripts/update.sh` when intentionally accepting newer formula versions.
