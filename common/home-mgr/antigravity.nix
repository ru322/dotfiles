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
    # agy は内蔵ターミナルサンドボックスに隔離を任せる。外側 bwrap は付けない。
    # /mnt/nas をワークスペースにすると内蔵サンドボックスがそこを mount する
    # ため、/mnt/nas 配下からの起動だけ拒否する。
    (pkgs.writeShellScriptBin "agy" ''
      set -eu
      case "$PWD/" in
        /mnt/nas/*)
          echo "agy: refusing to start from inside /mnt/nas (current directory: $PWD)" >&2
          exit 1
          ;;
      esac
      exec ${llmAgents.antigravity-cli}/bin/agy "$@"
    '')
  ];

  # OpenCode / Codex / Claude Code と共通のグローバル指示とスキル。
  home.file = (agentSkills ".gemini/config/skills") // {
    ".gemini/config/AGENTS.md".source = ../agents/AGENTS.md;
    ".gemini/config/skills/herdr-opencode" = {
      source = ../.gemini/skills/herdr-opencode;
      recursive = true;
    };
  };

  # agy 自身も settings.json を書き換えるので symlink にせず jq でマージする。
  # - 内蔵ターミナルサンドボックスを有効化
  # - /mnt/nas を read/write とも deny
  home.activation.agySettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    f="$HOME/.gemini/antigravity-cli/settings.json"
    run mkdir -p "$HOME/.gemini/antigravity-cli"
    [ -s "$f" ] || run sh -c "echo '{}' > \"$f\""
    tmp=$(mktemp)
    ${pkgs.jq}/bin/jq '
      .enableTerminalSandbox = true
      | .permissions = (.permissions // {})
      | .permissions.deny = (
          ((.permissions.deny // []) + ["read_file(/mnt/nas)", "write_file(/mnt/nas)"])
          | unique
        )
    ' "$f" > "$tmp"
    run mv "$tmp" "$f"
  '';
}
