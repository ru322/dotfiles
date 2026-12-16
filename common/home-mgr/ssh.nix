{
  config,
  lib,
  pkgs,
  ...
}:
{
  programs.ssh = {
    enable = true;
    # Home Manager used to inject a "Host *" block with OpenSSH's own default
    # values (addKeysToAgent no, no multiplexing, etc.). Those defaults will be
    # removed; opt out now and let OpenSSH and the system ssh_config decide.
    # /etc/ssh/ssh_config sets AddKeysToAgent yes (programs.ssh.extraConfig).
    enableDefaultConfig = false;

    # extraConfig requires a default host block to exist. Keep only the one
    # old default worth preserving: keys offered by the agent are added.
    matchBlocks."*".addKeysToAgent = "yes";

    extraConfig = ''
      Host heimdall
        User koyama
        HostName mprg508.lab.tuat.ac.jp
        Port 20201

      Host peace
        HostName 192.168.50.37
        User koyama
        ProxyJump heimdall
        ForwardAgent yes

      Host pigeon
        HostName 192.168.50.31
        User koyama
        ProxyJump heimdall

      Host kent
        HostName 192.168.50.39
        User koyama
        ProxyJump heimdall

      Host 192.168.50.37
        User koyama
        ForwardAgent yes
    '';
  };

  # OpenSSH rejects ~/.ssh/config when it is a symlink into /nix/store inside a
  # user namespace (e.g. Lutris/Steam FHS bwrap), where root-owned store files
  # appear as nobody (65534). Install a regular 0600 copy owned by the user.
  home.file.".ssh/config".enable = false;
  home.activation.sshConfig = lib.hm.dag.entryAfter [ "linkGeneration" ] ''
    run ${pkgs.coreutils}/bin/install -d -m 700 "$HOME/.ssh"
    run ${pkgs.coreutils}/bin/install -m 600 ${lib.escapeShellArg "${config.home.file.".ssh/config".source}"} "$HOME/.ssh/config"
  '';
}
