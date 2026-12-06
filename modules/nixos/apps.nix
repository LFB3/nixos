{ config, pkgs, ... }:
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
  ];
}
