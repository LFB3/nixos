{ ... }: {
  programs.git = {
    enable = true;
    settings.user = {
      name = "Luca Frauen-Berens";
      email = "LFB3@outlook.de";
    };
  };
}
