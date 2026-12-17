{ ... }: {
  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "Luca Frauen-Berens";
        email = "LFB3@outlook.de";
      };
      init.defaultBranch = "main";
    };
  };

  # GitHub-CLI; trägt sich zugleich als git-Credential-Helper für github.com ein
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
  };
}
