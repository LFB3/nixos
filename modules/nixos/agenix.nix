{ config, ... }:
{
  age.identityPaths = [ "/home/luca/.config/sops/age/keys.txt" ];

  age.secrets.user-password = {
    file = ../../secrets/user-password.age;
  };

  # Subidy-Zugangsdaten für Mopidy (modules/home/mopidy.nix), landet in /run/agenix/mopidy-subidy
  age.secrets.mopidy-subidy = {
    file = ../../secrets/mopidy-subidy.age;
    owner = "luca";
  };
}
