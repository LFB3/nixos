{ ... }: {
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    matchBlocks = {
      # Oracle-Cloud-Instanz: `ssh oracle`
      oracle = {
        hostname = "92.5.56.79";
        user = "opc";
        identityFile = "~/.ssh/id_rsa";
        addKeysToAgent = "yes";
      };

      "*" = { };
    };
  };
}
