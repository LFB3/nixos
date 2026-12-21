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
    claude-code
    inputs.claude-desktop.packages.${pkgs.stdenv.hostPlatform.system}.claude-desktop-fhs   # inoffizieller Linux-Build (aaddrick/claude-desktop-debian)
  ];
}
