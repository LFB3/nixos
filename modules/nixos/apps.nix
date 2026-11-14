{ config, pkgs, ... }:
{
  environment.systemPackages = with pkgs; [
    git
    curl
    wget
    htop
    ripgrep
    fd
    unzip
    vim

    # Entwicklung
    vscode
    jetbrains.rust-rover
    cargo
    rustc
    rustfmt
    clippy
    rust-analyzer
  ];
}