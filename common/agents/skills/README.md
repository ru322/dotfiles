# Agent Skills

Home Manager で OpenCode / Claude Code / Codex / Antigravity / pi に配る Agent Skills。
`common/home-mgr/agent-skills.nix` が `*/SKILL.md` を自動検出し、
各ツールのスキルディレクトリへリンクする。

## 追加方法

`self-add-skill` スキル、または次の手順に従う。

1. `common/agents/skills/<name>/SKILL.md` を作る。
2. `home-manager switch --flake path:.#<machine>` を実行する。

スキルは全ツール共通で配置される。

- OpenCode: `~/.config/opencode/skills/<name>`
- Claude Code: `~/.claude/skills/<name>`
- Codex: `~/.codex/skills/<name>`
- Antigravity: `~/.gemini/config/skills/<name>`
- pi: `~/.pi/agent/skills/<name>`

## 出典

外部から取り込んだスキルはここに記録する。

| Skill | Source | Notes |
|-------|--------|-------|
| `missing-tools` | [ryoppippi/dotfiles](https://github.com/ryoppippi/dotfiles) の `agents/skills/missing-tools` | 不足した CLI をグローバルインストールせず、direnv / comma / `nix run` / `nix shell` で解決する。 |
| `japanese-document-writing` | [OJII3/dotfiles](https://github.com/OJII3/dotfiles) の `modules/home/ai/skills/japanese-document-writing` | 日本語文書の構成・文体・表記ルール。 |
| `prune-comments-and-docs` | [OJII3/dotfiles](https://github.com/OJII3/dotfiles) の `modules/home/ai/skills/prune-comments-and-docs` | コードから導けない情報だけを残すコメント・文書の整理。 |
| `self-add-skill` | [OJII3/dotfiles](https://github.com/OJII3/dotfiles) の `modules/home/ai/skills/self-add-skill` | このリポジトリのパスと Home Manager 運用に合わせて改変。 |
| `nix-module-options` | [Omegaice/dotfiles](https://github.com/Omegaice/dotfiles) の `.claude/skills/nix-module-options` (OJII3/dotfiles 経由) | flake-parts 前提の式を、このリポジトリの plain flake 向けに改変。 |
