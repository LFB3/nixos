{ config, pkgs, inputs, ... }:
{
  # Dateien im LAN teilen (GUI); öffnet auch Port 53317 in der Firewall
  programs.localsend.enable = true;

  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    btop
    ripgrep
    fd
    unzip
    vim
    coppwr   # PipeWire-Graph/Patchbay
    blender
    mpv
    sox      # Audioaufnahme, u.a. für /voice in Claude Code
    nomacs   # Bildbetrachter (kann auch RAW/.nef)
    zapzap   # WhatsApp-Client
    scrcpy   # Android-Bildschirm spiegeln und steuern (per USB oder WLAN)
    android-tools   # adb und fastboot

    # Entwicklung
    gcc
    vscode
    jetbrains.rust-rover
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
    inputs.claude-code.packages.${pkgs.stdenv.hostPlatform.system}.claude-code   # sadjow/claude-code-nix (stündlich aktuell)
    inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop-fhs   # inoffizieller Linux-Build (aaddrick/claude-desktop-debian)
  ];
}
