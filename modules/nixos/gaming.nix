{ config, pkgs, ... }:
let
  # Java 21, mit -march=x86-64-v3 gebaut (Flags in `env` mergen!)
  java-v3 = pkgs.jdk21.overrideAttrs (old: {
    env = (old.env or {}) // {
      NIX_CFLAGS_COMPILE =
        (old.env.NIX_CFLAGS_COMPILE or "") + " -march=x86-64-v3 -mtune=generic -O3";
      NIX_CXXFLAGS_COMPILE =
        (old.env.NIX_CXXFLAGS_COMPILE or "") + " -march=x86-64-v3 -mtune=generic -O3";
    };

    configureFlags = (old.configureFlags or []) ++ [
      "--with-extra-cflags=-march=x86-64-v3 -mtune=generic -O3"
      "--with-extra-cxxflags=-march=x86-64-v3 -mtune=generic -O3"
    ];
  });
in {
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;

  hardware.steam-hardware.enable = true;

  programs.steam = {
    enable = true;
    # Proton-GE automatisch als Steam-Kompatibilitäts-Tool einbinden
    extraCompatPackages = [ pkgs.proton-ge-bin ];
  };

  programs.gamemode.enable = true;

  environment.systemPackages = with pkgs; [
    prismlauncher
    heroic
    java-v3
    gamemode
    mangohud
  ];
}