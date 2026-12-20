#!/usr/bin/env bash
# 非 Nix / スパコン環境向けの pi 用 bwrap サンドボックスラッパー（ホワイトリスト方式）。
# common/home-mgr/agent-sandbox.nix の pi ラッパーと同等の隔離を行う。
#
# 先頭オプション:
#   --no-bwrap       サンドボックスを使わず本体を直接起動する
#   --with-gh        ホストの gh auth token を GH_TOKEN として渡す
#   --pass-env NAME  ホストの環境変数 NAME を追加で転送する（複数回指定可）
set -euo pipefail

die() {
  echo "pi: $*" >&2
  exit 1
}

PI_PREFIX="${PI_AGENT_PREFIX:-$HOME/.local/share/pi-agent}"
PI_BIN="$PI_PREFIX/node_modules/.bin/pi"
MISE_DATA_DIR="${MISE_DATA_DIR:-$HOME/.local/share/mise}"
LOCAL_BIN="$HOME/.local/bin"
AGENTS_DIR="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

no_bwrap=0
with_gh=0
cli_pass_env=()

while [[ $# -gt 0 ]]; do
  case "$1" in
    --no-bwrap)
      no_bwrap=1
      shift
      ;;
    --with-gh)
      with_gh=1
      shift
      ;;
    --pass-env)
      [[ $# -ge 2 ]] || die "--pass-env requires a variable name"
      cli_pass_env+=("$2")
      shift 2
      ;;
    --pass-env=*)
      cli_pass_env+=("${1#--pass-env=}")
      shift
      ;;
    *)
      break
      ;;
  esac
done

[[ -x "$PI_BIN" ]] || die "pi binary not found at $PI_BIN (run dotfiles/install.sh)"

# bash など mise 未 activate 環境から呼ばれても node / mise ツールを見つけられるようにする。
effective_path="$PATH"
for p in "$MISE_DATA_DIR/shims" "$LOCAL_BIN"; do
  case ":$effective_path:" in
    *":$p:"*) ;;
    *) effective_path="$p:$effective_path" ;;
  esac
done

if [[ "$no_bwrap" -eq 1 ]]; then
  export PATH="$effective_path"
  export PI_SKIP_VERSION_CHECK=1
  exec "$PI_BIN" "$@"
fi

bwrap_bin="$(command -v bwrap 2>/dev/null || true)"
[[ -n "$bwrap_bin" ]] || die "bwrap not found (pass --no-bwrap to run unsandboxed)"

workspace="$(pwd -P)"
home_parent="$(dirname "$HOME")"

# 広すぎるディレクトリやシステム領域はワークスペースとして拒否する。
case "$workspace" in
  /|/home|/root|/nix|/etc|/usr|/var|/run|/tmp|/mnt|/media|/boot|/dev|/proc|/sys|/srv|/opt|"$HOME"|"$home_parent")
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

mkdir -p "$HOME/.pi"

args=()

add_ro() {
  if [[ -e "$1" ]]; then
    args+=(--ro-bind "$1" "$1")
  fi
}

add_rw() {
  if [[ -e "$1" ]]; then
    args+=(--bind "$1" "$1")
  fi
}

bind_or_symlink_ro() {
  local p="$1"
  if [[ -L "$p" ]]; then
    args+=(--symlink "$(readlink "$p")" "$p")
  elif [[ -e "$p" ]]; then
    args+=(--ro-bind "$p" "$p")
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

for p in /usr /etc /bin /sbin /lib /lib64; do
  bind_or_symlink_ro "$p"
done

if [[ -L /etc/resolv.conf ]]; then
  resolv_conf="$(readlink -f /etc/resolv.conf)"
  case "$resolv_conf" in
    /etc/*) ;;
    *) add_ro "$resolv_conf" ;;
  esac
fi

args+=(
  --cap-drop ALL
  --unshare-user
  --unshare-pid
  --unshare-ipc
  --disable-userns
  --die-with-parent
)

# $HOME は空の揮発 tmpfs にし、必要なツール・設定・自身の状態だけを生やす。
args+=(--perms 0700 --tmpfs "$HOME")

for p in \
  "$LOCAL_BIN" \
  "$MISE_DATA_DIR" \
  "$PI_PREFIX" \
  "$AGENTS_DIR" \
  "$HOME/.config/git/config" \
  "$HOME/.config/git/ignore" \
  "$HOME/.gitconfig"; do
  add_ro "$p"
done

add_rw "$HOME/.pi"

# 起動時のワークスペースだけを RW でバインドする。
args+=(--bind "$workspace" "$workspace" --chdir "$workspace")

# 環境変数は --clearenv で一度すべて落とし、ホワイトリストだけ転送する。
args+=(--clearenv)

pass_env() {
  local name="$1"
  case "$name" in
    ""|*[!A-Za-z0-9_]*|[0-9]*)
      die "invalid environment variable name: $name" ;;
  esac
  if [[ -n "${!name+x}" ]]; then
    args+=(--setenv "$name" "${!name}")
  fi
}

default_pass_env=(
  HOME USER LOGNAME SHELL
  TERM COLORTERM TERM_PROGRAM TERM_PROGRAM_VERSION
  LANG LC_ALL LC_CTYPE LC_COLLATE LC_MESSAGES LC_MONETARY LC_NUMERIC LC_TIME
  LC_ADDRESS LC_IDENTIFICATION LC_MEASUREMENT LC_NAME LC_PAPER LC_TELEPHONE
  TZ EDITOR VISUAL PAGER GIT_EDITOR GIT_PAGER
  NO_COLOR FORCE_COLOR CLICOLOR CLICOLOR_FORCE
  HTTP_PROXY HTTPS_PROXY NO_PROXY http_proxy https_proxy no_proxy
  TERMINFO_DIRS SSL_CERT_FILE
  PKG_CONFIG_PATH LD_LIBRARY_PATH LIBRARY_PATH C_INCLUDE_PATH CPLUS_INCLUDE_PATH
  CFLAGS CXXFLAGS LDFLAGS CC CXX AR RANLIB CMAKE_PREFIX_PATH
  PYTHONPATH VIRTUAL_ENV RUST_SRC_PATH NODE_PATH
)

for name in "${default_pass_env[@]}"; do
  pass_env "$name"
done
if [[ "${#cli_pass_env[@]}" -gt 0 ]]; then
  for name in "${cli_pass_env[@]}"; do
    pass_env "$name"
  done
fi

args+=(
  --setenv PATH "$effective_path"
  --setenv TMPDIR /tmp
  --setenv XDG_RUNTIME_DIR /tmp/runtime
  --setenv PI_SKIP_VERSION_CHECK 1
)

if [[ "$with_gh" -eq 1 ]]; then
  args+=(
    --dir /tmp/gh
    --chmod 0700 /tmp/gh
    --setenv GH_CONFIG_DIR /tmp/gh
  )
  gh_bin="$(PATH="$effective_path" command -v gh 2>/dev/null || true)"
  gh_token=""
  if [[ -n "$gh_bin" ]]; then
    gh_token="$("$gh_bin" auth token 2>/dev/null || true)"
  fi
  if [[ -n "$gh_token" ]]; then
    args+=(--setenv GH_TOKEN "$gh_token")
  else
    echo "pi: warning: --with-gh was set, but gh auth token returned nothing" >&2
  fi
fi

exec "$bwrap_bin" "${args[@]}" -- "$PI_BIN" "$@"
