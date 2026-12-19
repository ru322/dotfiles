---
name: nix-module-options
description: Query NixOS and Home Manager module options from this dotfiles flake without web search. Use when checking whether a module or option exists, listing options in a category, or getting an option's type, default, example, and declaration.
allowed-tools: Bash, Read
---

# Nix Module Options

Home Manager / NixOS のオプションを、Web の検索サイトを使わずに flake 評価で調べる。
このリポジトリは flake-parts を使っていないため、`flake.inputs` と `legacyPackages`
から直接 `pkgs` と `lib` を取り出す。

`./.` は dotfiles リポジトリのルートで実行する。`nix eval` は `--impure` を付ける。

## Home Manager

### オプションの存在確認

```bash
nix eval --impure --raw --expr '
  let
    flake = builtins.getFlake (toString ./.);
    system = "x86_64-linux";
    pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
    hmLib = pkgs.lib.extend (self: super: {
      hm = import "${flake.inputs.home-manager}/modules/lib" { lib = self; };
    });
    opts = (hmLib.evalModules {
      modules = import "${flake.inputs.home-manager}/modules/modules.nix" {
        lib = hmLib;
        pkgs = pkgs;
        check = false;
      };
    }).options;
  in
    if opts ? programs.git.enable then "EXISTS" else "NOT FOUND"
'
```

`programs.git.enable` の部分を調べたいオプションのパスに置き換える。

### オプションのドキュメントを取得

```bash
nix eval --impure --json --expr '
  let
    flake = builtins.getFlake (toString ./.);
    system = "x86_64-linux";
    pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
    hmLib = pkgs.lib.extend (self: super: {
      hm = import "${flake.inputs.home-manager}/modules/lib" { lib = self; };
    });
    opts = (hmLib.evalModules {
      modules = import "${flake.inputs.home-manager}/modules/modules.nix" {
        lib = hmLib;
        pkgs = pkgs;
        check = false;
      };
    }).options;
  in
    pkgs.lib.optionAttrSetToDocList opts
' | jq '.[] | select(.name == "programs.git")'
```

`jq` が無い場合は `--json` の出力をそのまま読むか、`--apply` で必要な項目だけを取り出す。

### カテゴリ内のオプション一覧

```bash
nix eval --impure --json --expr '
  let
    flake = builtins.getFlake (toString ./.);
    system = "x86_64-linux";
    pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
    hmLib = pkgs.lib.extend (self: super: {
      hm = import "${flake.inputs.home-manager}/modules/lib" { lib = self; };
    });
    opts = (hmLib.evalModules {
      modules = import "${flake.inputs.home-manager}/modules/modules.nix" {
        lib = hmLib;
        pkgs = pkgs;
        check = false;
      };
    }).options;
  in
    builtins.attrNames opts.programs
'
```

## NixOS

```bash
nix eval --impure --raw --expr '
  let
    flake = builtins.getFlake (toString ./.);
    system = "x86_64-linux";
    pkgs = flake.inputs.nixpkgs.legacyPackages.${system};
    opts = (pkgs.lib.evalModules {
      modules = import "${flake.inputs.nixpkgs}/nixos/modules/module-list.nix" ++ [
        { nixpkgs.hostPlatform = system; }
      ];
    }).options;
  in
    if opts ? services.openssh.enable then "EXISTS" else "NOT FOUND"
'
```

ドキュメント一覧とカテゴリ一覧は Home Manager と同じで、`opts` を
`pkgs.lib.optionAttrSetToDocList opts` に渡すか、`builtins.attrNames opts.<category>`
を使う。

## 見る項目

`optionAttrSetToDocList` の各要素には次が入る。

- `name`: オプションのフルパス
- `description`: 説明 (Markdown)
- `type`: 期待する値の型
- `default`: 既定値
- `example`: 使用例
- `declarations`: 定義元のファイル
- `readOnly`, `internal`, `visible`: 公開範囲

## 注意

- この式は upstream のモジュールだけを評価する。このリポジトリのカスタム設定は含まない。
- `system` は評価するマシンに合わせる。この dotfiles は `x86_64-linux` を前提にしている。
- 評価が遅いときは、存在確認だけにしてドキュメント取得を分ける。
- 厳格なサンドボックス内で `nix-daemon` ソケットが遮蔽されているときは `nix eval` が失敗するため、`--with-nix` 付きで起動する。
