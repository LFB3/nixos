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
