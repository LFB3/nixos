{ pkgs, ... }:
{
  # Sipeed Tang Nano (FT2232 "USB Debugger", 0403:6010): Zugriff für den
  # eingeloggten User ohne root/dialout (uaccess), damit Programmieren (JTAG)
  # und UART (/dev/ttyUSB*) ohne sudo funktionieren.
  services.udev.extraRules = ''
    SUBSYSTEM=="usb", ATTR{idVendor}=="0403", ATTR{idProduct}=="6010", TAG+="uaccess", MODE="0666"
    SUBSYSTEM=="tty", ATTRS{idVendor}=="0403", ATTRS{idProduct}=="6010", TAG+="uaccess", MODE="0666"
  '';

  environment.systemPackages = with pkgs; [
    openfpgaloader
  ];
}
