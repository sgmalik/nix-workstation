{ config, lib, pkgs, username, ... }:
{
  imports = [
    ./packages.nix
    ./shell.nix
  ];

  home = {
    inherit username;
    homeDirectory = "/Users/${username}";
    stateVersion = "25.05";

    sessionPath = [
      "$HOME/.local/bin"
      "$HOME/.bin"
      "$HOME/bin"
      "$HOME/scripts"
      "$HOME/go/bin"
    ];

    file = {
      ".config/nvim" = {
        source = ../config/nvim;
        recursive = true;
      };
      ".config/wezterm/wezterm.lua".source = ../config/wezterm/wezterm.lua;
      ".config/yabai/yabairc".source = ../config/yabai/yabairc;
      ".config/skhd/skhdrc".source = ../config/skhd/skhdrc;
      "scripts" = {
        source = ../scripts;
        recursive = true;
      };
    };

    activation.installMutableConfigs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      backup_root="$HOME/.nix-workstation-backup"
      if [[ ! -e "$backup_root/.complete" ]]; then
        $DRY_RUN_CMD mkdir -p "$backup_root"
        for path in \
          "$HOME/.config/karabiner/karabiner.json" \
          "$HOME/.config/herdr/config.toml" \
          "$HOME/.config/herdr/.plugins.lock" \
          "$HOME/.pi/agent"; do
          if [[ -e "$path" ]]; then
            $DRY_RUN_CMD cp -R "$path" "$backup_root/"
          fi
        done
        $DRY_RUN_CMD touch "$backup_root/.complete"
      fi

      $DRY_RUN_CMD mkdir -p \
        "$HOME/.config/karabiner" \
        "$HOME/.config/herdr" \
        "$HOME/.pi/agent/npm"

      $DRY_RUN_CMD install -m 0644 \
        ${../config/karabiner/karabiner.json} \
        "$HOME/.config/karabiner/karabiner.json"
      $DRY_RUN_CMD install -m 0644 \
        ${../config/herdr/config.toml} \
        "$HOME/.config/herdr/config.toml"
      $DRY_RUN_CMD install -m 0644 \
        ${../config/herdr/.plugins.lock} \
        "$HOME/.config/herdr/.plugins.lock"

      for directory in \
        agents extensions optional-agents optional-context optional-extensions \
        optional-prompts optional-skills provider-agents themes; do
        $DRY_RUN_CMD mkdir -p "$HOME/.pi/agent/$directory"
        $DRY_RUN_CMD ${pkgs.rsync}/bin/rsync -a --delete \
          --exclude node_modules \
          "${../config/pi}/$directory/" "$HOME/.pi/agent/$directory/"
      done

      for file in APPEND_SYSTEM.md router-models.json settings.json; do
        $DRY_RUN_CMD install -m 0644 \
          "${../config/pi}/$file" "$HOME/.pi/agent/$file"
      done

      for file in package.json package-lock.json; do
        $DRY_RUN_CMD install -m 0644 \
          "${../config/pi/npm}/$file" "$HOME/.pi/agent/npm/$file"
      done
    '';
  };

  programs.home-manager.enable = true;

  programs.git = {
    enable = true;
    # Identity is intentionally machine-local. Set it after bootstrap with:
    # git config --global user.name "Your Name"
    # git config --global user.email "you@example.com"
  };

  programs.neovim = {
    enable = true;
    defaultEditor = true;
    viAlias = true;
    vimAlias = true;
  };

  programs.tmux = {
    enable = true;
    extraConfig = builtins.readFile ../config/tmux/tmux.conf;
  };

  programs.fzf = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };
}
