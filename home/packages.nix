{ pkgs, ... }:
{
  home.packages = with pkgs; [
    # Core terminal workflow
    bat
    coreutils
    eza
    fd
    fzf
    gh
    git
    helix
    jq
    lazygit
    neovim
    ripgrep
    superfile
    the_silver_searcher
    tmux
    universal-ctags
    vim
    zoxide

    # Languages and package managers
    bun
    go
    nodejs_22
    python3
    uv
    pipx
    yarn

    # Development utilities
    clang-tools
    cmake
    ffmpeg
    fswatch
    gnumake
    golangci-lint
    gopls
    imagemagick
    nixfmt-rfc-style
    pkg-config
    poppler
    pre-commit
    ruff
    shellcheck
    sqlc
    watchman

    # Writing and documentation
    pandoc
    quarto
    typst

    # Runtime support for activation and scripts
    rsync
  ];
}
