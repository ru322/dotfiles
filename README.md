# dotfiles

NixOS / Home Manager の個人設定。flake で管理しています。

## 構成

```
flake.nix           # マシンごとの nixosConfigurations と homeConfigurations
machines/<name>/    # configuration.nix, hardware-configuration.nix, home.nix
common/nixos/       # 共通の NixOS モジュール (gnome/hyprland, fonts, fcitx5, docker, ...)
common/home-mgr/    # 共通の Home Manager モジュール (fish, kitty, neovim, gnome, ...)
common/.config/     # 上記モジュールから配置する設定ファイル
resources/          # 壁紙、SSH 公開鍵
```

マシン: `Satori`, `Alice`, `Nix`, `NixWSL`, `Orin` (NixOS + Home Manager)、
`Sakura` (Home Manager のみ)

## 適用

```bash
git clone <repo> ~/dotfiles
cd ~/dotfiles
sudo nixos-rebuild switch --flake path:.#<machine>
home-manager switch --flake path:.#<machine>
```

`path:` を付けると、Git に add する前の新規ファイルも含めて評価されます。

NixWSL では WSL の underlay が path MTU 1280 なのに eth0 が 1360 のままだと、
大きい HTTPS/TLS パケットが落ちて `cache.nixos.org` などへ接続できません。
`machines/NixWSL/configuration.nix` の systemd サービスで eth0 の MTU を 1280 に固定しています。

## AI エージェント共通の指示

`common/agents/AGENTS.md` を OpenCode / Codex / Claude Code / Antigravity / pi のグローバル指示として
共有しています。Home Manager が次の 5 か所に同じファイルを配置します。

- `~/.config/opencode/AGENTS.md` (OpenCode)
- `~/.codex/AGENTS.md` (Codex)
- `~/.claude/CLAUDE.md` (Claude Code)
- `~/.gemini/config/AGENTS.md` (Antigravity)
- `~/.pi/agent/AGENTS.md` (pi)

プロジェクト固有の指示は各リポジトリの `AGENTS.md` に書きます。OpenCode は
`AGENTS.md` が無いディレクトリでは `CLAUDE.md` を読むため、両方を置く必要はありません。

## AI エージェント共通のスキル

`common/agents/skills/<name>/SKILL.md` を 5 ツールで共有します。
`common/home-mgr/agent-skills.nix` がディレクトリを自動検出し、次の 5 か所にリンクします。

- `~/.config/opencode/skills/<name>` (OpenCode)
- `~/.claude/skills/<name>` (Claude Code)
- `~/.codex/skills/<name>` (Codex)
- `~/.gemini/config/skills/<name>` (Antigravity)
- `~/.pi/agent/skills/<name>` (pi)

スキルの追加は `common/agents/skills/README.md` と `self-add-skill` スキルを参照してください。
外部から取り込んだスキルの出典も同じ README に記録しています。

## AI エージェントのサンドボックス

`common/home-mgr/agent-sandbox.nix` が `opencode` / `claude` / `codex` / `pi` を bwrap で包みます。
これらはホワイトリスト方式（空の `/`・空の `$HOME` から許可パスのみバインド）で隔離します。
`agy` は dotfiles の bwrap で包まず、内蔵ターミナルサンドボックスに任せます。`common/.config/antigravity-cli/settings.json` の内容（`/mnt/nas` の deny 等）を activation 時に `~/.gemini/antigravity-cli/settings.json` へマージします。

- ルートは空の tmpfs を土台にし、OS 実行基盤（`/nix/store`, `/nix/var/nix/profiles`, `/bin`, `/usr`, `/lib`, `/lib64`, `/run/current-system`, `/etc`）だけを RO で公開します。
- `$HOME` も空の揮発 tmpfs にし、`~/.nix-profile` や `~/.config/git/config` 等の最小限の RO パスだけを生やします。別リポジトリや SSH 鍵、各種 CLI/クラウド認証、個人ディレクトリ、他エージェントの状態はデフォルトで不可視です。
- 書き込み可能なのは起動時のカレントディレクトリと、各エージェント自身の状態ディレクトリだけです（`opencode`: `~/.local/share/opencode`, `~/.local/state/opencode`, `~/.cache/opencode`、`claude`: `~/.claude`, `~/.claude.json`, `~/.cache/claude-cli-nodejs`、`codex`: `~/.codex`, `~/.local/state/codex`, `~/.cache/codex-runtimes`、`pi`: `~/.pi`）。`opencode` は `~/.config/opencode` も RO で公開します。
- 環境変数は `--clearenv` で一度落とし、端末・NixOS 基盤・ホスト側 `nix develop` のビルド用変数だけをホワイトリスト転送します。
- 先頭オプションで動作を切り替えられます（`--with-gh`: `GH_TOKEN` を一時付与、`--with-nix`: `nix-daemon` ソケットと `direnv` 許可リストをバインド、`--pass-env NAME`: 指定環境変数を追加転送、`--no-bwrap`: サンドボックスなしで起動）。
- `agy` は外側 bwrap を持たないため、agy 本体やサンドボックス外で承認されたコマンドまでは縛れません。SSH 鍵やクラウド認証も agy 本体から読めます。
- agy の `settings.json` は実ファイルとして管理し、`home-manager switch` 時に `enableTerminalSandbox` と `permissions` を `common/.config/antigravity-cli/settings.json` から上書きマージします（ログイン情報や `/config` の他項目は保持されます）。

- `opencode` は `--standalone` で起動し、ホストのバックグラウンドサービスには接続しません。
  さらに `service.json` を空に上書きするので、ホスト側サービスの API も叩けません。
- 追加で許可したいパスや環境変数は `codex.nix` / `claude.nix` / `pi.nix` の各プリセットに
  `extraWritable`, `extraReadOnly`, `passEnv` を渡して調整します。
- TUI のタブは `OPENCODE_CLI_CONFIG_CONTENT` で無効化しています (`tabs.mode: "off"`)。
  グローバルの `~/.config/opencode/cli.json` は変更しません。
- 既定では SSH 鍵も `GH_TOKEN` も渡さないため、`gh` が必要なときだけ `--with-gh` 付きで起動します。
- ホスト側で `nix develop` 済みのシェルから起動すれば devShell のツールはそのまま使えます。サンドボックス内で新たに `nix` コマンドを叩く場合だけ `--with-nix` を付けます。
- WSL で `/etc/resolv.conf` が `/mnt/wsl/resolv.conf` へのシンボリックリンクの
  場合も、DNS 設定だけは読み取り専用で戻すので名前解決できます。
- ネットワークは隔離していません (モデル API に接続するため)。

## Satori のデスクトップ

GNOME 50 (Wayland) を GDM から起動します。標準の GNOME の操作に合わせつつ、
Colloid-Dark の GTK テーマ + アイコン、Afterglow (Catppuccin Pink) カーソル、
blur-my-shell によるパネル/ドック/Overview のブラー（OJII3 さんの dotfiles を
参考）でまとめています。壁紙は `~/Pictures/Wallpapers` (無ければ `~/Pictures`)
の画像から 30 分ごとにランダムに切り替わります (ログイン直後と
`home-manager switch` 時にも適用)。アプリウィンドウ自体は透過しません。
画面左には常時表示のドック (Dash to Dock) があり、アプリの起動と切り替えが
できます。GNOME と kitty の設定は共通モジュールに置いて、Orin / Alice とも
共有しています。

- `common/nixos/gnome.nix`: GDM、GNOME セッション、ポータル、gnome-keyring
- `common/home-mgr/gnome.nix`: Colloid テーマ/アイコン/カーソル、壁紙
  ローテーション、左ドック、クリップボード履歴、blur-my-shell、
  ショートカット、AppIndicator
- `common/home-mgr/kitty.nix`: UDEV Gothic 35NF、角丸ウィンドウ、左の
  powerline タブバー
- `machines/Satori/gnome.nix`: ノート PC の電源設定のみ (AC 接続中は
  自動サスペンドしない、バッテリー時は 30 分)

ショートカットは GNOME 標準 (Super でアクティビティ、`Super+←/→` で
ウィンドウをタイル、`Super+Tab` で切り替え) に加えて、`Super+Return` で
kitty、`Super+E` で Nautilus、`Super+Q` でウィンドウを閉じます。
`Super+V` でクリップボード履歴を開いて選択できます
(通知一覧は `Super+M`)。ワークスペースは `Super+Ctrl+←/→` で移動します。
スクリーンショットは GNOME 標準の Print / Alt+Print / Shift+Print です。

## MATLAB (Satori, Alice)

MATLAB は distrobox (podman) のコンテナ内で動かします。Nix が管理するのは
コンテナ定義 (`common/home-mgr/matlab.nix`) とランチャーの `matlab` コマンドだけで、
本体はライセンス認証が必要なため初回に手動でインストールします。
インストール先は `$HOME` 配下なので、コンテナを作り直しても消えません。

```bash
distrobox assemble create --file ~/.config/distrobox/containers.ini  # 通常は HM の systemd ユニットが実行済み
distrobox enter matlab
wget https://www.mathworks.com/mpm/glnxa64/mpm && chmod +x mpm
./mpm install --release=R2026b \
  --destination=$HOME/.local/opt/MATLAB/R2026b \
  --products MATLAB   # 必要な Toolbox を追加
exit
matlab   # 初回起動時に MathWorks アカウントでサインインしてライセンス認証
```

### Toolbox・Simulink などの追加

MathWorks 製品は Add-On Explorer から入れられません。製品を選ぶと MATLAB が終了して
後段の `AddOnInstaller` に引き継ぐ仕組みですが、`distrobox enter` のセッションが
MATLAB と一緒に終わるため、インストーラも途中で消えます。代わりに MATLAB を終了してから
`mpm` で追加します (`mpm` は上の手順で取得したものをそのまま使えます)。

```bash
distrobox enter matlab
./mpm install --release=R2026b \
  --destination=$HOME/.local/opt/MATLAB/R2026b \
  --products Simulink Control_System_Toolbox   # 製品名のスペースは _
exit
```

File Exchange などのコミュニティ製アドオンは MATLAB を終了せずに入るので、
Add-On Explorer からそのまま入れられます。

リリースを変えるときは `matlab.nix` の `release` とイメージのタグを合わせて変更します。

## Neovim

2 つの設定を共存させています。

- `nvim` — 軽い編集用の最小構成 (`common/.config/nvim`)。LSP なし、補完・検索・git 差分だけ
- `lv` (`NVIM_APPNAME=lazyvim nvim` の fish abbr) — LazyVim (`common/.config/lazyvim`)

プラグインは Nix ではなく lazy.nvim で管理します。どちらの `lazy-lock.json` も
このリポジトリに直接書き込まれるので、プラグインのバージョンも Git で追跡されます。

## 旧インストーラー

`install.sh` / `install.ps1` は Nix を使わない環境向けの旧シンボリックリンク方式の
インストーラーで、現在はメンテしていません。
