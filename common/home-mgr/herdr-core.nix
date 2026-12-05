{ inputs, pkgs, ... }:
let
  llmAgents = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system};
in
{
  # herdr-app のラッパー内だけでなく、herdr-core / hc を単体でも使えるようにする。
  home.packages = [ llmAgents.herdr-core ];
}
