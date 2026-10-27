{ lib, ... }:
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;

    oh-my-zsh = {
      enable = true;
      theme = "robbyrussell";
      plugins = [ "git" ];
    };

    shellAliases = {
      n = "nvim";
      c = "clear";
      e = "exit";
      pip = "python -m pip";
      pip3 = "python -m pip";
      nrecent = "$HOME/scripts/fzf_listoldfiles.sh";
      nfind = "$HOME/scripts/zoxide_open_files_nvim.sh";
      fgh = "$HOME/scripts/fzf-git-help.sh";
      wzk = "$HOME/scripts/wezterm-help.sh";
      ybk = "$HOME/scripts/yabai-help.sh";
      help = "$HOME/scripts/aliases-help.sh";
      ls = "eza --no-filesize --long --color=always --icons=always --no-user";
      pi-readonly = "pi --tools read,ls,grep,find,ffgrep,fffind,subagent,gitnexus_query,gitnexus_impact,gitnexus_context,gitnexus_detect_changes --name read-only";
      pi-readonly-strict = "pi --no-extensions --no-skills --no-prompt-templates --tools read,ls,grep,find --name read-only-strict";
      pi-herdr-subagents = "PI_CODING_AGENT_DIR=$HOME/.pi/herdr-agent pi --name herdr-subagents";
    };

    initContent = lib.mkOrder 1000 (builtins.readFile ../config/zsh/init.zsh);
  };
}
