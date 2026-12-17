{
  nixConfig = {
    extra-substituters = [ "https://cache.numtide.com" ];
    extra-trusted-public-keys = [
      "niks3.numtide.com-1:DTx8wZduET09hRmMtKdQDxNNthLQETkc/yaX7M4qK0g="
    ];
  };

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.11";
    llm-agents.url = "github:numtide/llm-agents.nix";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.11";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    vscode-server = {
      url = "github:nix-community/nixos-vscode-server";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    gvfs-yazi = {
      url = "github:boydaihungst/gvfs.yazi";
      flake = false;
    };
    clipboard-yazi = {
      url = "github:XYenon/clipboard.yazi";
      flake = false;
    };
    nix-hazkey = {
      url = "github:aster-void/nix-hazkey";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    karukan = {
      # togatoga/karukan fork. The ru322/work branch adds the [conversion]
      # `predictive` toggle (prefix-match candidates).
      url = "github:ru322/karukan/ru322/work";
      flake = false;
    };
    yuki = {
      url = "git+ssh://git@github.com/ru322/yuki.git";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };
  outputs = inputs: {
    packages.x86_64-linux.fcitx5-karukan =
      inputs.nixpkgs.legacyPackages.x86_64-linux.callPackage ./common/pkgs/karukan.nix
        {
          src = inputs.karukan;
          rev = inputs.karukan.rev or null;
        };

    homeConfigurations = {
      Nix = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/Nix/home.nix
        ];
      };
      Alice = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
          # rider 2026.2.4 は既知の CVE で insecure 指定。修正版 (2026.3.x)
          # が nixpkgs 26.11 に入るまで許可する。
          config.permittedInsecurePackages = [ "rider-2026.2.4" ];
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/Alice/home.nix
        ];
      };
      NixWSL = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/NixWSL/home.nix
        ];
      };
      Satori = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
          config.permittedInsecurePackages = [ "rider-2026.2.4" ];
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/Satori/home.nix
        ];
      };
      Sakura = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/Sakura/home.nix
        ];
      };
      Orin = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
          config.permittedInsecurePackages = [ "rider-2026.2.4" ];
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/Orin/home.nix
        ];
      };
      dev = inputs.home-manager.lib.homeManagerConfiguration {
        pkgs = import inputs.nixpkgs {
          system = "x86_64-linux";
          config.allowUnfree = true;
        };
        extraSpecialArgs = {
          inherit inputs;
        };
        modules = [
          ./machines/dev/home.nix
        ];
      };
    };
    nixosConfigurations = {
      Nix = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          ./machines/Nix/configuration.nix
        ];
      };
      Alice = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs;
        };
        modules = [
          inputs.vscode-server.nixosModules.default
          ./common/nixos/fcitx5.nix
          ./machines/Alice/configuration.nix
        ];
      };
      NixWSL = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          inputs.nixos-wsl.nixosModules.default
          inputs.vscode-server.nixosModules.default
          ./machines/NixWSL/configuration.nix
        ];
      };
      Satori = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        specialArgs = {
          inherit inputs;
        };
        modules = [
          inputs.vscode-server.nixosModules.default
          ./common/nixos/fcitx5.nix
          ./machines/Satori/configuration.nix
        ];
      };
      Orin = inputs.nixpkgs.lib.nixosSystem {
        system = "x86_64-linux";
        modules = [
          inputs.vscode-server.nixosModules.default
          ./common/nixos/fcitx5.nix
          ./common/nixos/gnome.nix
          ./machines/Orin/configuration.nix
        ];
      };
    };
  };
}
