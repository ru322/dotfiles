{ config, inputs, ... }:
{
  imports = [
    inputs.yuki.homeManagerModules.default
  ];

  services.yuki = {
    enable = true;
    # DEEPSEEK_API_KEY=... を chmod 600 で配置する。
    environmentFile = "${config.home.homeDirectory}/.config/yuki/env";
  };
}
