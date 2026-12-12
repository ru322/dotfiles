# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).

{ pkgs, ... }:
let
  sshKeys = import ../../resources/ssh-keys/koyama.nix;
in
{
  imports = [
    # Include the results of the hardware scan.
    ./hardware-configuration.nix
    ../../common/nixos/ssh.nix
    ../../common/nixos/gnome.nix
    ../../common/nixos/nix.nix
    ../../common/nixos/programs.nix
    ../../common/nixos/fonts.nix
    ../../common/nixos/nixos-vscode-server.nix
    ../../common/nixos/tailscale.nix
    ../../common/nixos/steam.nix
    ../../common/nixos/gvfs.nix
    ../../common/nixos/podman.nix
  ];

  # The GNOME module (common/nixos/gnome.nix) enables GDM and the GNOME
  # portal stack; no compositor-specific session or portal overrides needed.

  # GNOME does not implement zwp_input_method_v2, so fcitx5's Wayland frontend
  # (used by niri/Hyprland) cannot work here. Let GTK/Qt applications talk to
  # fcitx5 through their IM modules instead; XMODIFIERS covers X11 apps.
  i18n.inputMethod.fcitx5.waylandFrontend = false;

  # Bootloader.
  boot.loader = {
    efi.canTouchEfiVariables = true;
    systemd-boot.enable = false;
    grub = {
      enable = true;
      device = "nodev";
      efiSupport = true;
      useOSProber = true;
      # Avoid GRUB 2.14 shim_lock verifier rejecting unsigned modules/kernels
      # when booting grubx64.efi directly without shim.
      extraGrubInstallArgs = [ "--disable-shim-lock" ];
    };
  };

  # Keep the classic OpenSSH agent (keys added by ssh-add survive across
  # sessions); GNOME's gcr agent would otherwise be installed as the only
  # agent. gcr-ssh-agent is enabled by default by the GNOME module.
  services.gnome.gcr-ssh-agent.enable = false;
  programs.ssh.startAgent = true;
  programs.ssh.extraConfig = ''
    AddKeysToAgent yes
  '';

  # As large as RAM so that the hibernation image fits. The systemd initrd
  # reads the swap file's resume offset from the HibernateLocation EFI
  # variable, so no resume= kernel parameter is needed.
  swapDevices = [
    {
      device = "/swapfile";
      size = 32 * 1024;
    }
  ];

  # Pause MPD before suspend so music doesn't resume on wake (MPD listens on 127.0.0.1:6600).
  powerManagement.powerDownCommands = ''
    ${pkgs.mpc}/bin/mpc -q -h 127.0.0.1 pause || true
  '';

  # NVIDIA (RTX). The open kernel modules are required for newer GPUs and
  # work on Turing and later; modesetting is required by Wayland (GDM).
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };
  services.xserver.videoDrivers = [ "nvidia" ];
  hardware.nvidia = {
    modesetting.enable = true;
    open = true;
    nvidiaSettings = true;
  };
  boot.kernelParams = [ "nvidia-drm.fbdev=1" ];

  networking.hostName = "Alice"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Bluetooth (BlueZ); pairing and device management use GNOME Settings.
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  # Set your time zone.
  time.timeZone = "Asia/Tokyo";

  # Select internationalisation properties.
  i18n.defaultLocale = "ja_JP.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "ja_JP.UTF-8";
    LC_IDENTIFICATION = "ja_JP.UTF-8";
    LC_MEASUREMENT = "ja_JP.UTF-8";
    LC_MONETARY = "ja_JP.UTF-8";
    LC_NAME = "ja_JP.UTF-8";
    LC_NUMERIC = "ja_JP.UTF-8";
    LC_PAPER = "ja_JP.UTF-8";
    LC_TELEPHONE = "ja_JP.UTF-8";
    LC_TIME = "ja_JP.UTF-8";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "jp";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # use the example session manager (no others are packaged yet so this is enabled by default,
    # no need to redefine it in your config for now)
    #media-session.enable = true;
  };

  # Front panel mic causes false-positive detection on the unused front
  # headphone jack (Node 0x1b), making ALC897 Auto-Mute silence the rear 3.5mm
  # Line Out (Node 0x14). Disable Node 0x1b while keeping Front Mic (Node 0x19).
  # Pass the patch to all HDA slots so card probe order changes do not matter;
  # [codec] restricts it to ALC897.
  hardware.firmware = [
    (pkgs.writeTextDir "lib/firmware/alc897-alice.fw" ''
      [codec]
      0x10ec0897 0x14629d77 0

      [pincfg]
      0x1b 0x411111f0
    '')
  ];
  boot.extraModprobeConfig = ''
    options snd-hda-intel patch=alc897-alice.fw,alc897-alice.fw,alc897-alice.fw
  '';

  # Enable touchpad support (enabled default in most desktopManager).
  # services.xserver.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."koyama" = {
    isNormalUser = true;
    description = "koyama";
    extraGroups = [
      "networkmanager"
      "wheel"
    ];
    openssh.authorizedKeys.keys = sshKeys;
  };

  # Install firefox.
  programs.firefox.enable = true;

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

  # List packages installed in system profile. To search, run:
  # $ nix search wget
  environment.systemPackages = with pkgs; [
    qt6Packages.fcitx5-configtool
    cifs-utils
    #  vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
    #  wget
  ];
  fileSystems."/mnt/nas" = {
    device = "//192.168.1.111/ru3";
    fsType = "cifs";
    options =
      let
        # this line prevents hanging on network split
        automount_opts = "x-systemd.automount,noauto,x-systemd.idle-timeout=60,x-systemd.device-timeout=5s,x-systemd.mount-timeout=5s";
      in
      [
        "${automount_opts},credentials=/etc/nixos/smb-secrets,uid=1000,gid=100,file_mode=0644,dir_mode=0755"
        "nofail"
      ];
  };

  nix = {
    settings = {
      experimental-features = [
        "nix-command"
        "flakes"
      ];
    };
  };

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # This value determines the NixOS release from which the default
  # settings for stateful data, like file locations and database versions
  # on your system were taken. It‘s perfectly fine and recommended to leave
  # this value at the release version of the first install of this system.
  # Before changing this value read the documentation for this option
  # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
  system.stateVersion = "25.11"; # Did you read the comment?

}
