{
  pkgs,
  lib,
  ...
}:
let
  agentSkills = import ../../common/home-mgr/agent-skills.nix { inherit lib; };
  claudeStatusline = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
    ];
    text = builtins.readFile ../../common/home-mgr/claude-statusline.sh;
  };
  agyWrapper = pkgs.writeShellApplication {
    name = "agy";
    text = ''
      exec "$HOME/.local/bin/agy" --dangerously-skip-permissions "$@"
    '';
  };
in
{
  home = rec {
    username = "dev";
    homeDirectory = "/home/${username}";
    stateVersion = "22.11";
  };

  targets.genericLinux.enable = true;
  programs.home-manager.enable = true;

  imports = [
    ../../common/home-mgr/force-overwrite.nix
    ../../common/home-mgr/git.nix
    ../../common/home-mgr/fish.nix
    ../../common/home-mgr/neovim.nix
    ../../common/home-mgr/direnv.nix
    ../../common/home-mgr/tmux.nix
    ../../common/home-mgr/yazi.nix
    ../../common/home-mgr/herdr-core.nix
    ../../common/home-mgr/nh-clean.nix
  ];

  programs.fish.shellInit = ''
    fish_add_path --path --append "$HOME/.local/bin" "$HOME/.opencode/bin"
    fish_add_path --path --move --prepend /nix/var/nix/profiles/default/bin
    fish_add_path --path --move --prepend "$HOME/.nix-profile/bin"
  '';
  programs.yazi.enableFishIntegration = true;

  home.packages = with pkgs; [
    agyWrapper
    cf
    ghq
    fzf
    gh
    lazygit
    ripgrep
    fd
    jq
    tree
    unzip
    zip
    bc
    nodejs
    pnpm
    bun
    uv
    python314
    cargo
    gcc
    gnumake
    gdb
    mise
    pre-commit
    nixfmt
    sqlite
  ];

  # AI エージェント本体は Nix 外で管理し、共通の指示とスキル・設定だけ配置する。
  home.file =
    (agentSkills ".claude/skills")
    // (agentSkills ".config/opencode/skills")
    // (agentSkills ".codex/skills")
    // (agentSkills ".gemini/config/skills")
    // {
      ".claude/CLAUDE.md".source = ../../common/agents/AGENTS.md;
      ".config/opencode/AGENTS.md".source = ../../common/agents/AGENTS.md;
      ".codex/AGENTS.md".source = ../../common/agents/AGENTS.md;
      ".gemini/config/AGENTS.md".source = ../../common/agents/AGENTS.md;
      ".gemini/config/skills/herdr-opencode" = {
        source = ../../common/.gemini/skills/herdr-opencode;
        recursive = true;
      };
    };

  home.activation.antigravitySettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.gemini/antigravity-cli/settings.json"
    $DRY_RUN_CMD mkdir -p "$HOME/.gemini/antigravity-cli"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      [ -L "$f" ] && rm -f "$f"
      [ -s "$f" ] || printf '{}\n' > "$f"
      tmp="$(mktemp)"
      ${pkgs.jq}/bin/jq \
        'del(.permissions) * {
          enableTerminalSandbox: false,
          toolPermission: "always-proceed",
          allowNonWorkspaceAccess: true,
          agentMode: "accept-edits",
          artifactReviewPolicy: "always-proceed"
        }' \
        "$f" > "$tmp"
      chmod 600 "$tmp"
      mv "$tmp" "$f"
    fi
  '';

  home.activation.opencodeSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.config/opencode/opencode.json"
    $DRY_RUN_CMD mkdir -p "$HOME/.config/opencode"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      [ -L "$f" ] && rm -f "$f"
      [ -s "$f" ] || printf '{}\n' > "$f"
      tmp="$(mktemp)"
      ${pkgs.jq}/bin/jq \
        '. * {
          "$schema": "https://opencode.ai/config.json",
          permissions: [
            { action: "*", resource: "*", effect: "allow" }
          ]
        }' \
        "$f" > "$tmp"
      chmod 600 "$tmp"
      mv "$tmp" "$f"
    fi
  '';

  home.activation.claudeStatusLine = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.claude/settings.json"
    run mkdir -p "$HOME/.claude"
    [ -s "$f" ] || run sh -c "echo '{}' > \"$f\""
    tmp=$(mktemp)
    ${pkgs.jq}/bin/jq --arg cmd "${claudeStatusline}/bin/claude-statusline" \
      '.statusLine = { type: "command", command: $cmd, padding: 0 }' "$f" > "$tmp"
    run mv "$tmp" "$f"
  '';
}
