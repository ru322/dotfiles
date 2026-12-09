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
in
{
  home.packages = [
    # agy は内蔵ターミナルサンドボックスに隔離を任せる。
    # 外側 bwrap では /mnt/nas だけを tmpfs で隠す。
    (sandbox.hideNas llmAgents.antigravity-cli "agy")
  ];

  # OpenCode / Codex / Claude Code と共通のグローバル指示とスキル。
  home.file = (agentSkills ".gemini/config/skills") // {
    ".gemini/config/AGENTS.md".source = ../agents/AGENTS.md;
    ".gemini/config/skills/herdr-opencode" = {
      source = ../.gemini/skills/herdr-opencode;
      recursive = true;
    };
  };

  # 以前の設定で enableTerminalSandbox=false が残っていても、内蔵サンドボックスを
  # 使う構成に戻す。agy 自身も settings.json を書き換えるので jq でマージする。
  home.activation.agyTerminalSandbox = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.gemini/antigravity-cli/settings.json"
    run mkdir -p "$HOME/.gemini/antigravity-cli"
    [ -s "$f" ] || run sh -c "echo '{}' > \"$f\""
    tmp=$(mktemp)
    ${pkgs.jq}/bin/jq '.enableTerminalSandbox = true' "$f" > "$tmp"
    run mv "$tmp" "$f"
  '';
}
