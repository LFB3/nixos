{ config, pkgs, ... }:
{
  boot.kernelParams = [ "nvidia_drm.modeset=1" ];

  # Seit NixOS 24.11 heißt das "hardware.graphics" (vorher "hardware.opengl")
  hardware.graphics.enable = true;

  services.xserver.videoDrivers = [ "nvidia" ];

  hardware.nvidia = {
    modesetting.enable = true;
    open = false;              # proprietäre Treiber
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;
  };

  # Für Hyprland/Wayland + NVIDIA
  environment.sessionVariables = {
    LIBVA_DRIVER_NAME = "nvidia";
    GBM_BACKEND = "nvidia-drm";
    __GLX_VENDOR_LIBRARY_NAME = "nvidia";
  };
}