{ config, pkgs, ... }:
{
  programs.vicinae = {
    enable = true;
    # settings = { };  # -> wird zu ~/.config/vicinae/settings.json
  };
}