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

    # GUI applications are audited or installed separately by
    # scripts/provision-apps.sh so IT-provisioned apps are not replaced.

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
