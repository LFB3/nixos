{ config, pkgs, ... }: {
  xdg.userDirs = {
    enable = true;
    createDirectories = true;
    documents = "${config.home.homeDirectory}/Dokumente";
    pictures = "${config.home.homeDirectory}/Bilder";
    music = "${config.home.homeDirectory}/Musik";
    download = "${config.home.homeDirectory}/Downloads";
  };
}
