# Empfänger der agenix-Secrets. Verwendung (aus /etc/nixos):
#   cd /etc/nixos/secrets && AGENIX_RULES=agenix-rules.nix agenix -e mopidy-subidy.age
let
  luca = "age13u3hatg8wldgzuvfxx7d3wu8vv6ql7aajsd0u7v3zzl93kcee3tq6xmmfm"; # ~/.config/sops/age/keys.txt
  laptop = "age17vcqvhhczgnmcquk8mluhnmlgza0qwcnsw9tlmwh62pmmdj5sd2qcck34r"; # keys.txt auf dem Laptop
  oracle = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIIP+6iOmNR+mORFUXnG3bc0DQaR5dB+J2WAEs0TkYo7"; # /etc/ssh/ssh_host_ed25519_key.pub
in
{
  "mopidy-subidy.age".publicKeys = [ luca ];
  "wireguard-laptop.age".publicKeys = [ laptop ];
  "cloudflared-token.age".publicKeys = [ luca oracle ];
  "webhook-secret.age".publicKeys = [ luca oracle ];
  "mc-forwarding-secret.age".publicKeys = [ luca oracle ];
  "luckperms-db-password.age".publicKeys = [ luca oracle ];
}
