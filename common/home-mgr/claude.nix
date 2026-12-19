{ inputs, pkgs, lib, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  sandbox = import ./agent-sandbox.nix { inherit pkgs; };
  agentSkills = import ./agent-skills.nix { inherit lib; };
  statusline = pkgs.writeShellApplication {
    name = "claude-statusline";
    runtimeInputs = [ pkgs.jq pkgs.coreutils ];
    text = builtins.readFile ./claude-statusline.sh;
  };
in
{
    home.packages = [
        # ホワイトリスト方式の bwrap で隔離する。
        (sandbox.claude { pkg = llmAgents.claude-code; })
        llmAgents.claude-desktop
    ];

    # OpenCode / Codex / Antigravity / pi と共通のグローバル指示とスキル。
    home.file =
      (agentSkills ".claude/skills")
      // {
        ".claude/CLAUDE.md".source = ../agents/AGENTS.md;
      };

    # settings.json は Claude Code 自身も書き換えるので symlink にせず、
    # statusLine キーだけ jq でマージする
    home.activation.claudeStatusLine = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      f="$HOME/.claude/settings.json"
      run mkdir -p "$HOME/.claude"
      [ -s "$f" ] || run sh -c "echo '{}' > \"$f\""
      tmp=$(mktemp)
      ${pkgs.jq}/bin/jq --arg cmd "${statusline}/bin/claude-statusline" \
        '.statusLine = { type: "command", command: $cmd, padding: 0 }' "$f" > "$tmp"
      run mv "$tmp" "$f"
    '';
}
