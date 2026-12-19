# common/agents/skills 配下のスキルを、指定したスキルディレクトリへリンクする。
# OpenCode / Claude Code / Codex / Antigravity / pi で同じスキルを共有する。
{ lib }:
let
  skillsDir = ../agents/skills;
  skillNames = builtins.attrNames (
    lib.filterAttrs (_: type: type == "directory") (builtins.readDir skillsDir)
  );
in
targetDir:
lib.listToAttrs (
  map (name: {
    name = "${targetDir}/${name}";
    value = {
      source = skillsDir + "/${name}";
      recursive = true;
    };
  }) skillNames
)
