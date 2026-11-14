{ config, pkgs, inputs, ... }:
let
  # Java 21, mit -march=x86-64-v3 gebaut.
  java-v3 = pkgs.jdk21.overrideAttrs (old: {
    NIX_CFLAGS_COMPILE = "-march=x86-64-v3 -mtune=generic -O3";
    NIX_CXXFLAGS_COMPILE = "-march=x86-64-v3 -mtune=generic -O3";

    configureFlags = (old.configureFlags or []) ++ [
      "--with-extra-cflags=-march=x86-64-v3 -mtune=generic -O3"
      "--with-extra-cxxflags=-march=x86-64-v3 -mtune=generic -O3"
    ];
  });

  proton-ge = inputs.nix-gaming.packages.${pkgs.system}.proton-ge;
in {
  # 32-Bit-Grafiktreiber: nötig für Steam/Proton-Spiele
  hardware.graphics.enable = true;
  hardware.graphics.enable32Bit = true;

  # udev-Regeln für Steam-Controller
  hardware.steam-hardware.enable = true;

  programs.steam.enable = true;

  # GameMode ist eine NixOS-Option
  programs.gamemode.enable = true;

  # MangoHud: hier NUR als Paket (Config siehe Home-Manager)
  environment.systemPackages = with pkgs; [
    prismlauncher
    proton-ge
    java-v3
    gamemode
    mangohud
  ];
}