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

  # OpenCode / Codex / Claude Code / pi と共通のグローバル指示とスキル。
  home.file = (agentSkills ".gemini/config/skills") // {
    ".gemini/config/AGENTS.md".source = ../agents/AGENTS.md;
    ".gemini/config/skills/herdr-opencode" = {
      source = ../.gemini/skills/herdr-opencode;
      recursive = true;
    };
  };

  # agy 自身がオンボーディングや /config で settings.json を書き換えるため、
  # symlink にせず dotfiles 側の管理キーだけ jq でマージする。
  home.activation.antigravitySettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.gemini/antigravity-cli/settings.json"
    $DRY_RUN_CMD mkdir -p "$HOME/.gemini/antigravity-cli"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      [ -L "$f" ] && rm -f "$f"
      [ -s "$f" ] || printf '{}\n' > "$f"
      tmp="$(mktemp)"
      ${pkgs.jq}/bin/jq --arg home "$HOME" --slurpfile base ${../.config/antigravity-cli/settings.json} \
        '($base[0] | .permissions.allow |= map(gsub("/home/koyama"; $home))) as $b | . * $b' \
        "$f" > "$tmp"
      chmod 600 "$tmp"
      mv "$tmp" "$f"
    fi
  '';
}
