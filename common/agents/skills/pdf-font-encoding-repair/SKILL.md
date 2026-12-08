---
name: pdf-font-encoding-repair
description: PDF の数式記号や特殊記号が豆腐・欠字になるときの診断と、PowerPoint 出力の Symbol サブセットの font encoding 修復。Firefox (PDF.js) や poppler でだけ欠け、MuPDF や Ghostscript では正しく出る場合に使う。
---

# PDF Font Encoding Repair

## 診断

PDF の記号が豆腐や空白になるとき、まずフォントが埋め込まれているかを確認する。埋め込み済みなら、システムへのフォント追加では直らない。

1. `pdffonts input.pdf` で問題のフォントが `emb yes` になっているか確認する。
2. 同じページを複数のレンダラで描画し、差が出るか比較する。候補は `pdftoppm`（poppler）、`mutool draw`（MuPDF）、Ghostscript である。
3. Firefox で開く場合はブラウザーコンソールも見る。`Cannot load system font` が出ないなら、フォント未検出ではなく埋め込みフォントの解釈の問題である。

## 原因

PowerPoint は Symbol フォントをサブセット化するとき、`/Encoding /WinAnsiEncoding` を宣言しながら、埋め込み TrueType に Unicode cmap `(3,1)` を付けないことがある。cmap が Mac Roman `(1,0)` と symbol `(3,0)` だけになるため、WinAnsi のコードを Unicode に変換して cmap を引く PDF.js と poppler は、`0xF2`（積分記号）や `0xA5`（無限大）のグリフに到達できない。Ghostscript と MuPDF は symbol cmap を補うフォールバックを持つので、同じ PDF でも正しく描画する。

## 修復

`scripts/fix_symbol_fonts.py` は、Mac Roman cmap から WinAnsi の Unicode cmap を生成し、対象フォントの `FontFile2` を差し替える。pikepdf と fonttools を使う。

```bash
nix shell --impure --expr '
  let pkgs = import <nixpkgs> { };
  in pkgs.python3.withPackages (ps: [ ps.pikepdf ps.fonttools ])
' -c python3 scripts/fix_symbol_fonts.py input.pdf -o fixed.pdf
```

`<nixpkgs>` を解決できない環境では、dotfiles の flake 入力から `pkgs` を作る。

```bash
nix shell --impure --expr '
  let
    home = builtins.getEnv "HOME";
    flake = builtins.getFlake (toString (/. + home + "/dotfiles"));
    pkgs = import flake.inputs.nixpkgs { system = builtins.currentSystem; };
  in pkgs.python3.withPackages (ps: [ ps.pikepdf ps.fonttools ])
' -c python3 scripts/fix_symbol_fonts.py input.pdf -o fixed.pdf
```

`-o` を省くと `<input>.fixed.pdf` に書く。元の PDF は上書きしない。

## 確認

1. `pdftoppm -f <page> -l <page> -png -r 100 fixed.pdf out` で問題のページを描画し、欠字が消えていることを確認する。
2. Firefox で `fixed.pdf` を開き、同じページを確認する。
3. 全ページを描画して他のページにも欠字が残っていないか確認する。

## 注意

- 対象は `/BaseFont` に `Symbol` を含む simple TrueType フォントだけである。CID フォントや他のフォントは変更しない。`--font-name` で一致する名前を変えられる。
- テキストはアウトライン化しないため、選択と検索は維持される。
- 修復で直らない場合は、Ghostscript でテキストをアウトライン化する方法がある。表示は直るが、テキスト選択と検索は失われる。

  ```bash
  nix run nixpkgs#ghostscript -- -q -dNOPAUSE -dBATCH \
    -sDEVICE=pdfwrite -dNoOutputFonts -o outlined.pdf input.pdf
  ```
