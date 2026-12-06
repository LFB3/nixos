# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Überblick

NixOS-Flake (nixos-unstable) für Lucas zwei Maschinen: `laptop` (HP 250 G10, WLAN) und `pc` (Gaming-PC, NVIDIA RTX 3080, Dualboot mit Windows). Kommentare und README sind auf Deutsch.

## Befehle

```sh
sudo nixos-rebuild switch --flake /etc/nixos#pc        # bzw. #laptop
nix build .#nixosConfigurations.pc.config.system.build.toplevel --no-link   # nur bauen/prüfen, ohne Aktivierung
nix flake check
nix-build -E 'with import <nixpkgs> {}; callPackage ./pkgs/tobii-linux.nix {}' --no-out-link   # einzelnes Paket aus pkgs/
```

Neue Dateien müssen vor dem Build mit `git add` (mind. `git add -N`) bekannt gemacht werden, sonst sieht der Flake sie nicht.

## Architektur

- `flake.nix` definiert `nixosConfigurations.{laptop,pc}`. Beide laden `hosts/<host>/default.nix` + `modules/nixos/default.nix` + agenix, home-manager (`modules/home-manager.nix`) und stylix. Zusätzlich gibt es ein standalone `homeConfigurations.luca`.
- `hosts/<host>/` enthält nur Host-Spezifisches (Hardware-Config, Hostname, Bootloader, host-eigene Module wie `nvidia.nix`, `secureboot.nix`, `gaming/star-citizen.nix`, `networking/{pc,laptop}.nix`).
- `modules/nixos/` ist gemeinsames System-Config; `default.nix` ist die Importliste. Neue gemeinsame Module dort eintragen, host-spezifische nur im jeweiligen Host importieren.
- `modules/home/` ist die home-manager-Config für User `luca` (Hyprland, Waybar, Kitty, Firefox, Vesktop, Mako, ...); `modules/home/default.nix` ist die Importliste. Per-Programm-Dateien liegen als `<programm>.nix`, ggf. mit gleichnamigem Unterordner für Rohkonfig-Dateien.
- `pkgs/` enthält selbstgeschriebene Pakete (z.B. `tobii-linux.nix`), die per `pkgs.callPackage` direkt im Host eingebunden werden (kein Overlay).
- `server/` (untracked) enthält Docker-Compose-Dateien, nicht Teil des Flakes.
- Secrets: agenix (`secrets/*.age`, Identity in `~/.config/sops/age/keys.txt`). `secrets.nix` ist gitignored; Vorlage `secrets.nix.example`.
- Secure Boot auf dem PC via lanzaboote (`modules/nixos/secureboot.nix`, Keys in `/var/lib/sbctl`); es ersetzt systemd-boot, deshalb `mkForce false` darauf.
- Unfree-Pakete sind global erlaubt (`modules/nixos/unfree.nix`).
