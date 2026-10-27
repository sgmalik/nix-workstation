{ self, pkgs, username, ... }:
{
  nixpkgs.hostPlatform = "aarch64-darwin";

  nix = {
    enable = true;
    settings.experimental-features = [ "nix-command" "flakes" ];
  };

  system = {
    configurationRevision = self.rev or self.dirtyRev or null;
    primaryUser = username;
    stateVersion = 6;
  };

  users.users.${username} = {
    name = username;
    home = "/Users/${username}";
  };

  programs.zsh.enable = true;

  environment.systemPackages = [ pkgs.vim ];

  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  homebrew = {
    enable = true;

    brews = [
      "herdr"
    ];

    casks = [
      "claude-code"
      "docker-desktop"
      "dropzone"
      "karabiner-elements"
      "mactex"
      "raycast"
      "wezterm"
    ];

    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "none";
    };
  };

  services.yabai = {
    enable = true;
    enableScriptingAddition = true;
    extraConfig = builtins.readFile ../config/yabai/yabairc;
  };

  services.skhd = {
    enable = true;
    skhdConfig = builtins.readFile ../config/skhd/skhdrc;
  };
}
