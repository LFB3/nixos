{ config, pkgs, ... }:
{
  home.file.".zshrc".source = ./zsh/zshrc;
  home.file.".zprofile".source = ./zsh/zprofile;
}