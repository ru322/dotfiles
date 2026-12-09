{
  inputs,
  pkgs,
  lib,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  agentSkills = import ./agent-skills.nix { inherit lib; };
in
{
  home.packages = [
    # agy は内蔵ターミナルサンドボックスに隔離を任せる。dotfiles では包まない。
    llmAgents.antigravity-cli
  ];

  # OpenCode / Codex / Claude Code と共通のグローバル指示とスキル。
  home.file = (agentSkills ".gemini/config/skills") // {
    ".gemini/config/AGENTS.md".source = ../agents/AGENTS.md;
    ".gemini/config/skills/herdr-opencode" = {
      source = ../.gemini/skills/herdr-opencode;
      recursive = true;
    };
    # agy の設定。agy 自身も書き換えるため force で dotfiles 側を正にする。
    ".gemini/antigravity-cli/settings.json" = {
      source = ../.config/antigravity-cli/settings.json;
      force = true;
    };
  };
}
