{ inputs, pkgs, lib, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  sandbox = import ./agent-sandbox.nix { inherit pkgs; };
  agentSkills = import ./agent-skills.nix { inherit lib; };
  opencode = pkgs.symlinkJoin {
    name = "opencode";
    paths = [ llmAgents.opencode2 ];
    postBuild = ''
      mv $out/bin/opencode2 $out/bin/opencode
    '';
  };
in
{
  # OpenCode / Codex / pi で共有するグローバル指示とスキル。
  home.file =
    (agentSkills ".config/opencode/skills")
    // (agentSkills ".codex/skills")
    // (agentSkills ".pi/agent/skills")
    // {
      ".config/opencode/AGENTS.md".source = ../agents/AGENTS.md;
      ".codex/AGENTS.md".source = ../agents/AGENTS.md;
      ".pi/agent/AGENTS.md".source = ../agents/AGENTS.md;
    };

  programs.codex = {
    enable = true;
    package = llmAgents.codex;
  };
  home.packages = [
    # ホワイトリスト方式の bwrap で隔離する。
    (sandbox.opencode { pkg = opencode; })
    # programs.codex が入れる本物の codex より優先して、ラッパーを PATH に置く。
    # cfg.package は本物のままなので、ホームマネージャーのバージョン判定は壊れない。
    (lib.hiPrio (sandbox.codex { pkg = llmAgents.codex; }))
    (sandbox.pi { pkg = llmAgents.pi; })
    pkgs.bubblewrap
  ];
}
