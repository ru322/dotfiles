---
name: self-add-skill
description: Home Manager 管理下の dotfiles に新しい Agent Skill を追加する手順。ユーザーが新しいスキルを作りたいとき、~/.claude/skills や ~/.codex/skills に直接作らず common/agents/skills/ に追加して home-manager switch で反映する。dotfiles ではなくプロジェクト単位でスキルを追加する場合は使わない。
---

# Self Add Skill

このリポジトリでは、スキルは Nix Home Manager が管理している。`~/.config/opencode/skills/`、
`~/.claude/skills/`、`~/.codex/skills/`、`~/.gemini/config/skills/`、`~/.pi/agent/skills/` に直接ファイルを作っても、次の
`home-manager switch` で管理外のファイルとして残るか、上書きされる。

新しいスキルは `common/agents/skills/<skill-name>/SKILL.md` に追加する。

## 手順

### 1. スキル情報を決める

- スキル名: ディレクトリ名に使う。英小文字・数字・ハイフンのみの kebab-case。
- description: いつ使うスキルかを 1〜2 文で書く。モデルはこの文を見てスキルを選ぶ。
- 本文: 手順、判断基準、参照するファイルを書く。

### 2. ディレクトリと SKILL.md を作る

```bash
mkdir -p ~/dotfiles/common/agents/skills/<skill-name>
```

```markdown
---
name: <skill-name>
description: <いつ使うか>
---

<スキルの本文>
```

補助ファイルを置く場合は、`SKILL.md` と同じディレクトリ配下に
`references/`、`scripts/`、`assets/` などを作る。スキル本文からの相対パスで参照する。

### 3. 配置を確認する

`common/home-mgr/agent-skills.nix` が `common/agents/skills/*` を自動で検出し、
次の 5 か所にリンクする。

- `~/.config/opencode/skills/<skill-name>` (OpenCode)
- `~/.claude/skills/<skill-name>` (Claude Code)
- `~/.codex/skills/<skill-name>` (Codex)
- `~/.gemini/config/skills/<skill-name>` (Antigravity)
- `~/.pi/agent/skills/<skill-name>` (pi)

特定のツールだけに配りたい場合は、`agent-skills.nix` のリンク先を分けるか、
スキル側に `tools` 相当の情報を足す。現在は全ツール共通でよい。

### 4. 適用する

新しいファイルは flake の評価対象に含める必要がある。`path:` を付けると
Git に add していないファイルも含まれる。

```bash
cd ~/dotfiles
home-manager switch --flake path:.#<machine>
```

`git add` してから `.#<machine>` で評価してもよい。コミットはこの指示に従って
行い、プッシュと PR はユーザーが行う。

### 5. 確認する

```bash
ls -l ~/.config/opencode/skills/<skill-name>
ls -l ~/.claude/skills/<skill-name>
ls -l ~/.codex/skills/<skill-name>
ls -l ~/.gemini/config/skills/<skill-name>
ls -l ~/.pi/agent/skills/<skill-name>
```

## 注意

- `name` と `description` は frontmatter に必ず入れる。description が無いと
  モデルの一覧に出ない。
- スキル名を変えると配置先も変わる。既存名との重複を避ける。
- 外部から取り込んだスキルは、`common/agents/skills/README.md` の出典表に追記する。
