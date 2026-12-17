{
  inputs,
  pkgs,
  lib,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  agentSkills = import ../../common/home-mgr/agent-skills.nix { inherit lib; };
  opencode = pkgs.symlinkJoin {
    name = "opencode";
    paths = [ llmAgents.opencode2 ];
    postBuild = ''
      mv $out/bin/opencode2 $out/bin/opencode
    '';
  };
  claudeStatusline = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = [
      pkgs.jq
      pkgs.coreutils
    ];
    text = builtins.readFile ../../common/home-mgr/claude-statusline.sh;
  };
in
{
  home = rec {
    username = "koyama";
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
    ../../common/home-mgr/antigravity.nix
  ];

  programs.yazi.enableFishIntegration = true;

  programs.codex = {
    enable = true;
    package = llmAgents.codex;
  };

  home.sessionVariables = {
    # Nix 管理の opencode が自己更新を試さないようにする。
    OPENCODE_DISABLE_AUTOUPDATE = "1";
  };

  # Incus 自体を隔離境界とし、エージェントは bwrap と GUI を付けずに入れる。
  home.packages =
    (with pkgs; [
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
    ])
    ++ [
      llmAgents.claude-code
      opencode
    ];

  home.file =
    (agentSkills ".claude/skills")
    // (agentSkills ".config/opencode/skills")
    // (agentSkills ".codex/skills")
    // {
      ".claude/CLAUDE.md".source = ../../common/agents/AGENTS.md;
      ".config/opencode/AGENTS.md".source = ../../common/agents/AGENTS.md;
      ".codex/AGENTS.md".source = ../../common/agents/AGENTS.md;
    };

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
