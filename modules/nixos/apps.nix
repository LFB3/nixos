{ config, pkgs, inputs, ... }:
{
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
    nomacs   # Bildbetrachter (kann auch RAW/.nef)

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
