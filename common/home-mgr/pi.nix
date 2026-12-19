{
  inputs,
  pkgs,
  lib,
  ...
}:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  sandbox = import ./agent-sandbox.nix { inherit pkgs; };
  agentSkills = import ./agent-skills.nix { inherit lib; };
  piSettingsFile = ../agents/pi/settings.json;
in
{
  # OpenCode / Codex / Claude Code / Antigravity と共通のグローバル指示とスキル。
  home.file = (agentSkills ".pi/agent/skills") // {
    ".pi/agent/AGENTS.md".source = ../agents/AGENTS.md;
  };

  home.packages = [
    # ホワイトリスト方式の bwrap で隔離する。
    (sandbox.pi { pkg = llmAgents.pi; })
    pkgs.bubblewrap
  ];

  # settings.json は pi 自身も /settings やモデル選択で書き換えるため symlink にせず、
  # common/agents/pi/settings.json のキーだけを jq でマージする。
  home.activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="$HOME/.pi/agent/settings.json"
    $DRY_RUN_CMD mkdir -p "$(dirname "$settings")"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      if [ ! -s "$settings" ]; then
        printf '{}\n' > "$settings"
      fi
      tmp="$(mktemp)"
      if ${pkgs.jq}/bin/jq --slurpfile base ${piSettingsFile} '. * $base[0]' "$settings" > "$tmp"; then
        chmod 644 "$tmp"
        mv "$tmp" "$settings"
      else
        rm -f "$tmp"
      fi
    fi
  '';
}
