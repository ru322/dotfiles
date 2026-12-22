{ pkgs, ... }:
{
  imports = [ ./vscode.nix ];

  fonts.fontconfig.enable = true;

  home.packages = with pkgs; [
    github-copilot-cli
    nodejs
    pre-commit
    nixfmt-rfc-style
    gcc
    gnumake
    gdb
    uv
    python314
    cargo
    cloudflare-warp
    cf
    docker-compose
    supabase-cli
    postgresql
    typst
    pnpm
    mise
    ripgrep
    tree
    flex
    qpdf
    poppler-utils
    bison
    tshark
    tmux
    zellij
    bc
    ghq
    fzf
    ffmpeg
    gh
    unzip
    zip
    gtkwave
    iverilog
    lazygit
    fossil
    sqlite
    bun
  ];
}
