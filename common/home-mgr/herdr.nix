{ inputs, pkgs, lib, config, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
  font = config.my.terminalFont;
  notifySend = "${pkgs.libnotify}/bin/notify-send";
in
{
  # スマホ版は SSH 先で herdr-core (hc) を実行する。herdr-app のラッパーは
  # アプリ内の PATH にしか core を足さないので、単体でも入れておく。
  imports = [
    ./herdr-core.nix
    ./terminal-font.nix
  ];

  # herdr 自身が常駐サーバーと PTY を管理し、中でエージェントを動かすため、
  # bwrap ラッパーは付けず素の状態で入れる。
  home.packages = [
    llmAgents.herdr
    # GUI 版 (デスクトップアプリ)。TUI とは別のアプリで、設定は
    # ~/.config/herdr-app に置く。llm-agents のラッパーが PATH に
    # herdr-core を足すので、アプリ自身による curl | sh は起きない。
    llmAgents."herdr-app"
  ];

  # herdr-app は settings.json を自分で書き換える (zoom, sounds など) ため、
  # Home Manager でファイルごと symlink するとアプリ側の保存が壊れる。
  # 代わりに activation でフォントのキーだけを kitty と揃えてマージする。
  # レイアウト (layouts/*.json) がフォントを指定している場合はそちらが優先。
  home.activation.herdrAppFont = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    settings="$HOME/.config/herdr-app/settings.json"
    $DRY_RUN_CMD mkdir -p "$(dirname "$settings")"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      if [ ! -f "$settings" ]; then
        printf '{}\n' > "$settings"
      fi
      tmp="$(mktemp)"
      ${pkgs.jq}/bin/jq \
        --arg font ${lib.escapeShellArg font.family} \
        --argjson size ${toString (font.sizePt * 4 / 3)} \
        '.font = $font | .font_size = $size' \
        "$settings" > "$tmp"
      chmod 644 "$tmp"
      mv "$tmp" "$settings"
    fi
  '';

  # herdr-app の通知を OS のデスクトップ通知に流す mod。
  # 既定の toast mod の代わりに notify-send を呼び、アプリ内の通知は閉じる。
  home.file = {
    ".config/herdr-app/mods/os-toast/mod.json".text = ''
      { "place": "none" }
    '';
    ".config/herdr-app/mods/os-toast/main.js".text = ''
      import { View, div } from "gpui-kit";
      import { checking, closeOverlay, exec, props } from "herdr";

      const NOTIFY = "${notifySend}";

      export default class OsToast extends View {
        init(_props, _cx) {
          if (checking()) return;
          const p = props() ?? {};
          const title = p.title || "herdr-app";
          const args = ["-a", "herdr-app", "-u", p.level === "error" ? "critical" : "normal"];
          args.push(title);
          if (p.body) args.push(p.body);
          exec(NOTIFY, args, { timeout: 5000 }).catch(() => {});
          if (p.overlay != null) closeOverlay(p.overlay);
        }

        render() {
          return div();
        }
      }
    '';
  };

  # "toast" はレイアウト root のフィールドなので、各レイアウトに mod を指定する。
  home.activation.herdrAppToast = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    layouts="$HOME/.config/herdr-app/layouts"
    $DRY_RUN_CMD mkdir -p "$layouts"
    if [ -z "''${DRY_RUN_CMD:-}" ]; then
      for file in "$layouts"/*.json; do
        [ -f "$file" ] || continue
        tmp="$(mktemp)"
        if ${pkgs.jq}/bin/jq '.toast = "os-toast"' "$file" > "$tmp" 2>/dev/null; then
          chmod 644 "$tmp"
          mv "$tmp" "$file"
        else
          rm -f "$tmp"
        fi
      done
    fi
  '';
}
