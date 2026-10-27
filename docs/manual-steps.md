# Manual setup after bootstrap

macOS privacy controls and account authentication cannot be safely pre-approved by Nix.

## Karabiner-Elements

1. Open Karabiner-Elements once.
2. Approve its system extension when macOS requests it.
3. Grant the requested Input Monitoring and Accessibility permissions.
4. Open Karabiner-EventViewer and confirm key events are visible.
5. Verify the imported `Default` profile contains:
   - MacBook modifier-key configuration
   - yabai keybindings
   - fzf-git shell bindings
   - Super+Shift+V sysdiagnose suppression

Karabiner's active JSON is copied from `config/karabiner/karabiner.json`. Automatic backup history is intentionally excluded.

## yabai and skhd

Grant Accessibility permission to yabai, skhd, and the terminal application.

The migrated yabai setup enables the Scripting Addition. This provides the existing workflow but requires a compatible macOS/SIP configuration. A managed work Mac may prohibit changing SIP. If so:

1. Set `services.yabai.enableScriptingAddition = false` in `darwin/default.nix`.
2. Remove any yabai behavior that requires the Scripting Addition.
3. Run `./scripts/rebuild.sh`.

The current skhd configuration is empty because the active window-management keybindings live in Karabiner. skhd remains installed and enabled for future bindings.

## Applications and accounts

GUI applications are not installed by nix-darwin. Audit IT-provisioned applications without making changes:

```bash
./scripts/provision-apps.sh
```

Only if IT permits Homebrew cask installation, missing applications can be installed separately with `./scripts/provision-apps.sh --install-missing`.

Open and authenticate these as needed:

- GitHub CLI: `gh auth login`
- Claude Code: `claude`
- Pi: `pi`
- Docker Desktop
- Dropzone
- Raycast

## Git identity

Set an identity appropriate to the machine. It is deliberately not managed by Nix.

```bash
git config --global user.name "Your Name"
git config --global user.email "you@example.com"
```

## MacTeX

MacTeX is installed through Homebrew because it uses a native macOS package. Confirm it with:

```bash
pdflatex --version
```

A new terminal may be required before `/Library/TeX/texbin` appears on `PATH`.
