{ ... }: {
  programs.kitty = {
    enable = true;
    settings = {
      # Nie nachfragen, wenn ein Kitty-Fenster geschlossen wird
      confirm_os_window_close = 0;
    };
  };
}
