# Minecraft-Netzwerk auf `oracle`: gemeinsame Basis für Proxy und Backends.
# Aufbau und Entscheidungen: docs/minecraft-spec.md. Die Server selbst stehen in proxy.nix, lobby.nix und lifesteal.nix.
{ config, lib, inputs, ... }:
{
  imports = [
    inputs.agenix.nixosModules.default
    inputs.nix-minecraft.nixosModules.minecraft-servers
    ./mariadb.nix
    ./luckperms.nix
    ./proxy.nix
    ./lobby.nix
    ./lifesteal.nix
  ];

  nixpkgs.overlays = [ inputs.nix-minecraft.overlay ];

  services.minecraft-servers = {
    enable = true;
    eula = true;
    # Ports öffnen wir selbst: nur der Proxy ist von außen erreichbar (proxy.nix).
    openFirewall = false;
  };

  # Gemeinsames Secret für das moderne Velocity-Forwarding (Proxy und alle Backends).
  # Entschlüsselt mit dem SSH-Host-Key der VM nach /run/agenix/mc-forwarding-secret.
  age.secrets.mc-forwarding-secret = {
    file = ../../../../secrets/mc-forwarding-secret.age;
    owner = "minecraft";
    group = "minecraft";
    mode = "0400";
  };

  # Ein Deploy startet keinen Minecraft-Dienst neu (kickt sonst alle Spieler).
  # Änderungen gelten beim Nachtneustart oder nach manuellem `systemctl restart`.
  systemd.services = lib.mapAttrs' (
    name: _: lib.nameValuePair "minecraft-server-${name}" { restartIfChanged = lib.mkForce false; }
  ) config.services.minecraft-servers.servers;
}
