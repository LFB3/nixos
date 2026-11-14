# NixOS-Flake (Luca)

Zwei Maschinen:
- `laptop` — HP 250 G10, WLAN (NetworkManager + iwd)
- `pc` — Gaming-PC, Ethernet, NVIDIA RTX 3080, Dualboot mit Windows

## Erste Schritte (pro Maschine)

1. Repo nach `~/nixos` klonen.
2. Hardware-Config erzeugen und in `hosts/<host>/hardware-configuration.nix` eintragen:
   ```sh
   sudo nixos-generate-config --show-hardware-config