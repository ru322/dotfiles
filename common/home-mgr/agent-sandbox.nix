# AI コーディングエージェント用の bwrap ラッパー（ホワイトリスト方式）。
#
# 空のルートと空の $HOME から組み立て、OS 実行基盤（RO）、ワークスペース（RW）、
# エージェント自身の状態ディレクトリ（RW）だけを公開する。環境変数も --clearenv
# の上でホワイトリスト転送する。
#
# 先頭オプション:
#   --no-bwrap       サンドボックスを使わず本体を直接起動する
#   --with-gh        ホストの gh auth token を GH_TOKEN として渡す
#   --with-nix       nix-daemon ソケットと direnv 許可リストをバインドする
#   --pass-env NAME  ホストの環境変数 NAME を追加で転送する（複数回指定可）
{ pkgs }:
let
  lib = pkgs.lib;
  bwrap = "${pkgs.bubblewrap}/bin/bwrap";
  coreutils = pkgs.coreutils;

  defaultPassEnv = [
    # 基本・端末
    "HOME"
    "USER"
    "LOGNAME"
    "SHELL"
    "PATH"
    "TERM"
    "COLORTERM"
    "TERM_PROGRAM"
    "TERM_PROGRAM_VERSION"
    "LANG"
    "LC_ALL"
    "LC_CTYPE"
    "LC_COLLATE"
    "LC_MESSAGES"
    "LC_MONETARY"
    "LC_NUMERIC"
    "LC_TIME"
    "LC_ADDRESS"
    "LC_IDENTIFICATION"
    "LC_MEASUREMENT"
    "LC_NAME"
    "LC_PAPER"
    "LC_TELEPHONE"
    "TZ"
    "EDITOR"
    "VISUAL"
    "PAGER"
    "GIT_EDITOR"
    "GIT_PAGER"
    "NO_COLOR"
    "FORCE_COLOR"
    "CLICOLOR"
    "CLICOLOR_FORCE"
    "HTTP_PROXY"
    "HTTPS_PROXY"
    "NO_PROXY"
    "http_proxy"
    "https_proxy"
    "no_proxy"

    # NixOS 実行基盤
    "LOCALE_ARCHIVE"
    "LOCALE_ARCHIVE_2_27"
    "TZDIR"
    "TERMINFO_DIRS"
    "NIX_LD"
    "NIX_LD_LIBRARY_PATH"
    "NIX_PROFILES"
    "SSL_CERT_FILE"
    "NIX_SSL_CERT_FILE"

    # ホスト側で入った nix develop / devShell 用のビルド変数
    "IN_NIX_SHELL"
    "PKG_CONFIG_PATH"
    "LD_LIBRARY_PATH"
    "LIBRARY_PATH"
    "C_INCLUDE_PATH"
    "CPLUS_INCLUDE_PATH"
    "NIX_CFLAGS_COMPILE"
    "NIX_LDFLAGS"
    "CC"
    "CXX"
    "AR"
    "RANLIB"
    "CMAKE_PREFIX_PATH"
    "PYTHONPATH"
    "VIRTUAL_ENV"
    "RUST_SRC_PATH"
    "NODE_PATH"
  ];

  # stateDirs / stateFiles / extraWritable / extraReadOnly:
  #   絶対パス、または $HOME からの相対パス。
  workspace =
    {
      pkg,
      bin,
      stateDirs ? [ ],
      stateFiles ? [ ],
      extraWritable ? [ ],
      extraReadOnly ? [ ],
      passEnv ? [ ],
      extraEnv ? { },
      extraBwrapSetup ? "",
      extraCmdSetup ? "",
    }:
    let
      envArgs = lib.concatMapStringsSep "\n" (
        name:
        "args+=( --setenv ${lib.escapeShellArg name} ${lib.escapeShellArg extraEnv.${name}} )"
      ) (builtins.attrNames extraEnv);
      directEnvExports = lib.concatMapStringsSep "\n" (
        name: "export ${name}=${lib.escapeShellArg extraEnv.${name}}"
      ) (builtins.attrNames extraEnv);
    in
    pkgs.writeShellScriptBin bin ''
      set -eu

      die() {
        echo "${bin}: $*" >&2
        exit 1
      }

      no_bwrap=0
      with_gh=0
      with_nix=0
      cli_pass_env=()

      while [ "$#" -gt 0 ]; do
        case "$1" in
          --no-bwrap)
            no_bwrap=1
            shift
            ;;
          --with-gh)
            with_gh=1
            shift
            ;;
          --with-nix)
            with_nix=1
            shift
            ;;
          --pass-env)
            [ "$#" -ge 2 ] || die "--pass-env requires a variable name"
            cli_pass_env+=( "$2" )
            shift 2
            ;;
          --pass-env=*)
            cli_pass_env+=( "''${1#--pass-env=}" )
            shift
            ;;
          *)
            break
            ;;
        esac
      done

      if [ "$no_bwrap" -eq 1 ]; then
        ${directEnvExports}
        exec ${pkg}/bin/${bin} "$@"
      fi

      workspace=$(pwd -P)

      resolve_path() {
        case "$1" in
          /*) printf '%s\n' "$1" ;;
          *)  printf '%s\n' "$HOME/$1" ;;
        esac
      }

      # 広すぎるディレクトリやシステム領域・NAS 配下はワークスペースとして拒否する。
      case "$workspace" in
        /mnt/nas|/mnt/nas/*)
          die "refusing to start from inside /mnt/nas (current directory: $workspace)" ;;
        /|/home|/root|/nix|/etc|/usr|/var|/run|/tmp|/mnt|/media|/boot|/dev|/proc|/sys|/srv|/opt|"$HOME")
          die "refusing to use $workspace as a workspace" ;;
        /nix/*|/etc/*|/usr/*|/var/*|/run/*|/dev/*|/proc/*|/sys/*|/boot/*|/mnt/*|/media/*)
          die "refusing to use $workspace as a workspace" ;;
      esac

      for p in \
        "$HOME/.ssh" \
        "$HOME/.gnupg" \
        "$HOME/.config" \
        "$HOME/.local" \
        "$HOME/.cache" \
        "$HOME/.gemini" \
        "$HOME/.claude" \
        "$HOME/.codex" \
        "$HOME/.pi"; do
        case "$p/" in
          "$workspace"/*) die "refusing to use $workspace as a workspace (it contains $p)" ;;
        esac
        case "$workspace/" in
          "$p"/*) die "refusing to use $workspace as a workspace (it is inside $p)" ;;
        esac
      done

      state_dirs=()
      ${lib.concatMapStringsSep "\n" (
        p: ''state_dirs+=( "$(resolve_path ${lib.escapeShellArg p})" )''
      ) stateDirs}

      state_files=()
      ${lib.concatMapStringsSep "\n" (
        p: ''state_files+=( "$(resolve_path ${lib.escapeShellArg p})" )''
      ) stateFiles}

      for d in "''${state_dirs[@]}"; do
        ${coreutils}/bin/mkdir -p "$d"
      done
      for f in "''${state_files[@]}"; do
        ${coreutils}/bin/mkdir -p "$(${coreutils}/bin/dirname "$f")"
        if [ ! -e "$f" ]; then
          ${coreutils}/bin/touch "$f"
        fi
      done

      args=()

      add_ro() {
        if [ -e "$1" ]; then
          args+=( --ro-bind "$1" "$1" )
        fi
      }
      add_rw() {
        if [ -e "$1" ]; then
          args+=( --bind "$1" "$1" )
        fi
      }

      # OS 実行基盤（RO）。ルート自体は bwrap 既定の空 tmpfs を使う。
      args+=(
        --dir /run
        --dir /var/tmp
        --chmod 1777 /var/tmp
        --symlink /run /var/run
        --tmpfs /tmp
        --chmod 1777 /tmp
        --dir /tmp/runtime
        --chmod 0700 /tmp/runtime
        --dev /dev
        --tmpfs /dev/shm
        --chmod 1777 /dev/shm
        --proc /proc
      )

      for p in \
        /nix/store \
        /nix/var/nix/profiles \
        /nix/profile \
        /bin \
        /usr \
        /lib \
        /lib64 \
        /run/current-system \
        /etc; do
        add_ro "$p"
      done

      # WSL の /etc/resolv.conf は /mnt/wsl/resolv.conf への symlink なので実体も戻す。
      if [ -L /etc/resolv.conf ]; then
        resolv_conf=$(${coreutils}/bin/readlink -f /etc/resolv.conf)
        case "$resolv_conf" in
          /etc/*|/nix/store/*) ;;
          *) add_ro "$resolv_conf" ;;
        esac
      fi

      args+=(
        --cap-drop ALL
        --unshare-user
        --unshare-pid
        --unshare-ipc
        --disable-userns
        # --new-session は制御端末から切り離すため SIGWINCH が届かず、
        # kitty などのリサイズに TUI が追従しなくなる。
        # TIOCSTI は最近のカーネルでは既定で無効 (dev.tty.legacy_tiocsti=0)。
        --die-with-parent
      )

      if [ "$with_nix" -eq 1 ]; then
        add_rw /nix/var/nix/daemon-socket
        add_ro /nix/var/nix/db
      fi

      # $HOME は空の揮発 tmpfs にし、必要なプロファイル・設定・自身の状態だけを生やす。
      args+=( --perms 0700 --tmpfs "$HOME" )

      for p in \
        "$HOME/.nix-profile" \
        "$HOME/.local/state/nix/profile" \
        "$HOME/.config/git/config" \
        "$HOME/.config/git/ignore" \
        "$HOME/.gitconfig"; do
        add_ro "$p"
      done

      if [ "$with_nix" -eq 1 ]; then
        add_ro "$HOME/.local/share/direnv"
      fi

      for p in "''${state_dirs[@]}" "''${state_files[@]}"; do
        add_rw "$p"
      done
      ${lib.concatMapStringsSep "\n" (
        p: ''add_ro "$(resolve_path ${lib.escapeShellArg p})"''
      ) extraReadOnly}
      ${lib.concatMapStringsSep "\n" (
        p: ''add_rw "$(resolve_path ${lib.escapeShellArg p})"''
      ) extraWritable}

      ${extraBwrapSetup}

      # 起動時のワークスペースだけを RW でバインドする。
      args+=( --bind "$workspace" "$workspace" --chdir "$workspace" )

      # 環境変数は --clearenv で一度すべて落とし、ホワイトリストだけ転送する。
      args+=( --clearenv )

      pass_env() {
        local name="$1"
        case "$name" in
          ""|*[!A-Za-z0-9_]*|[0-9]*)
            die "invalid environment variable name: $name" ;;
        esac
        if [ -n "''${!name+x}" ]; then
          args+=( --setenv "$name" "''${!name}" )
        fi
      }

      ${lib.concatMapStringsSep "\n" (
        name: "pass_env ${lib.escapeShellArg name}"
      ) (defaultPassEnv ++ passEnv)}
      for name in "''${cli_pass_env[@]}"; do
        pass_env "$name"
      done

      args+=(
        --setenv TMPDIR /tmp
        --setenv XDG_RUNTIME_DIR /tmp/runtime
      )

      ${envArgs}

      if [ "$with_gh" -eq 1 ]; then
        # gh は設定ディレクトリが無いと動かないため空の /tmp/gh を割り当てる。
        args+=(
          --dir /tmp/gh
          --chmod 0700 /tmp/gh
          --setenv GH_CONFIG_DIR /tmp/gh
        )
        gh_token=$(${pkgs.gh}/bin/gh auth token 2>/dev/null || true)
        if [ -n "''${gh_token:-}" ]; then
          args+=( --setenv GH_TOKEN "$gh_token" )
        else
          echo "${bin}: warning: --with-gh was set, but gh auth token returned nothing" >&2
        fi
      fi

      cmd_args=()
      ${extraCmdSetup}

      exec ${bwrap} "''${args[@]}" -- ${pkg}/bin/${bin} "''${cmd_args[@]}" "$@"
    '';

  opencode =
    {
      pkg,
      bin ? "opencode",
      extraWritable ? [ ],
      extraReadOnly ? [ ],
      passEnv ? [ ],
    }:
    workspace {
      inherit
        pkg
        bin
        extraWritable
        passEnv
        ;
      extraReadOnly = [ ".config/opencode" ] ++ extraReadOnly;
      stateDirs = [
        ".local/share/opencode"
        ".local/state/opencode"
        ".cache/opencode"
      ];
      extraEnv = {
        # Nix がバージョンを管理しているので、自己更新は試させない。
        OPENCODE_DISABLE_AUTOUPDATE = "1";
        # タブは使わない。グローバルの cli.json は触らず、このラッパー経由の
        # 起動にだけ適用する。
        OPENCODE_CLI_CONFIG_CONTENT = ''{"tabs":{"mode":"off"}}'';
      };
      # service.json にはホスト側バックグラウンドサービスの URL とパスワードが
      # 入っている。サンドボックス内から localhost 経由でその API を叩かれると
      # bwrap の外でツールが実行されてしまうので、空のファイルで上書きする。
      extraBwrapSetup = ''
        exec {state_service_fd}<<< '{}'
        args+=( --perms 0600 --bind-data "$state_service_fd" "$HOME/.local/state/opencode/service.json" )
        if [ -f "$HOME/.config/opencode/service.json" ]; then
          exec {config_service_fd}<<< '{}'
          args+=( --perms 0600 --ro-bind-data "$config_service_fd" "$HOME/.config/opencode/service.json" )
        fi
      '';
      # OpenCode V2 は既定で共有バックグラウンドサービスに接続する。ホスト側で
      # 既にサービスが動いているとツールがサンドボックスの外で実行されてしまう
      # ので、プライベートサーバーをサンドボックス内で起動させる。
      # service/serve/acp/debug/plugin/pair/upgrade は --standalone を受け付けない。
      extraCmdSetup = ''
        standalone=1
        case "''${1-}" in
          service|serve|acp|debug|plugin|pair|upgrade)
            standalone=0 ;;
        esac
        if [ "$standalone" -eq 1 ]; then
          cmd_args+=( --standalone )
        fi
      '';
    };

  claude =
    {
      pkg,
      bin ? "claude",
      extraWritable ? [ ],
      extraReadOnly ? [ ],
      passEnv ? [ ],
    }:
    workspace {
      inherit
        pkg
        bin
        extraWritable
        extraReadOnly
        passEnv
        ;
      stateDirs = [
        ".claude"
        ".cache/claude-cli-nodejs"
      ];
      stateFiles = [
        ".claude.json"
      ];
    };

  codex =
    {
      pkg,
      bin ? "codex",
      extraWritable ? [ ],
      extraReadOnly ? [ ],
      passEnv ? [ ],
    }:
    workspace {
      inherit
        pkg
        bin
        extraWritable
        extraReadOnly
        passEnv
        ;
      stateDirs = [
        ".codex"
        ".local/state/codex"
        ".cache/codex-runtimes"
      ];
    };

  pi =
    {
      pkg,
      bin ? "pi",
      extraWritable ? [ ],
      extraReadOnly ? [ ],
      passEnv ? [ ],
    }:
    workspace {
      inherit
        pkg
        bin
        extraWritable
        extraReadOnly
        passEnv
        ;
      stateDirs = [
        ".pi"
      ];
      extraEnv = {
        # Nix がバージョンを管理しているため起動時の更新確認を止める。
        PI_SKIP_VERSION_CHECK = "1";
      };
    };
in
{
  inherit
    workspace
    opencode
    claude
    codex
    pi
    ;
}
