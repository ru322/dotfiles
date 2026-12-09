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
    # RO ベース + 機密マスク + 選択的 RW で隔離する。
    # herdr-opencode スキルで herdr CLI を使うため、agy のみ .config/herdr を許可する。
    (sandbox.agy {
      pkg = llmAgents.antigravity-cli;
      unmasked = [ ".config/herdr" ];
    })
    pkgs.jq
  ];

  # OpenCode / Codex / Claude Code と共通のグローバル指示とスキル。
  home.file = (agentSkills ".gemini/config/skills") // {
    ".gemini/config/AGENTS.md".source = ../agents/AGENTS.md;
    ".gemini/config/skills/herdr-opencode" = {
      source = ../.gemini/skills/herdr-opencode;
      recursive = true;
    };
  };

  # agy の内蔵ターミナルサンドボックスは外側 bwrap の mount namespace と
  # 衝突する。agy 自身も settings.json を書き換えるので symlink にせず、
  # このキーだけ jq でマージする。
  home.activation.agyTerminalSandbox = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.gemini/antigravity-cli/settings.json"
    run mkdir -p "$HOME/.gemini/antigravity-cli"
    [ -s "$f" ] || run sh -c "echo '{}' > \"$f\""
    tmp=$(mktemp)
    ${pkgs.jq}/bin/jq '.enableTerminalSandbox = false' "$f" > "$tmp"
    run mv "$tmp" "$f"
  '';
}
