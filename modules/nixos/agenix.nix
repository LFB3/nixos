{ config, ... }:
{
  age.identityPaths = [ "/home/luca/.config/sops/age/keys.txt" ];

  age.secrets.user-password = {
    file = ../../secrets/user-password.age;
  };
}
