{ pkgs, ... }:
let
  peaceMount = pkgs.writeShellApplication {
    name = "peace-mount";
    runtimeInputs = with pkgs; [
      coreutils
      sshfs
      util-linux
    ];
    text = ''
      remote="peace:''${1:-}"
      mountpoint="$HOME/mnt/peace"
      mkdir -p "$mountpoint"

      if mountpoint -q "$mountpoint"; then
        echo "already mounted: $mountpoint"
        exit 0
      fi

      sshfs \
        -o reconnect,ServerAliveInterval=15,ServerAliveCountMax=3 \
        "$remote" "$mountpoint"
      echo "mounted: $remote -> $mountpoint"
    '';
  };

  peaceUmount = pkgs.writeShellApplication {
    name = "peace-umount";
    runtimeInputs = with pkgs; [
      util-linux
    ];
    text = ''
      mountpoint="$HOME/mnt/peace"

      # NixOS では SUID ラッパー (/run/wrappers/bin/fusermount3) を使う必要があるため、
      # pkgs.fuse3 を runtimeInputs に含めずホスト PATH 上の fusermount3 を呼ぶ。
      if [ "''${1:-}" = "-f" ] || [ "''${1:-}" = "--lazy" ]; then
        fusermount3 -uz "$mountpoint"
        echo "lazy-unmounted: $mountpoint"
        exit 0
      fi

      if ! mountpoint -q "$mountpoint"; then
        echo "not mounted: $mountpoint"
        exit 0
      fi

      fusermount3 -u "$mountpoint"
      echo "unmounted: $mountpoint"
    '';
  };
in
{
  home.packages = [
    pkgs.sshfs
    peaceMount
    peaceUmount
  ];
}
