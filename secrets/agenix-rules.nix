# Empfänger der agenix-Secrets. Verwendung (aus /etc/nixos):
#   cd /etc/nixos/secrets && AGENIX_RULES=agenix-rules.nix agenix -e mopidy-subidy.age
let
  luca = "age17vcqvhhczgnmcquk8mluhnmlgza0qwcnsw9tlmwh62pmmdj5sd2qcck34r"; # ~/.config/sops/age/keys.txt
  oracle = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIIIP+6iOmNR+mORFUXnG3bc0DQaR5dB+J2WAEs0TkYo7"; # /etc/ssh/ssh_host_ed25519_key.pub
in
{
  "mopidy-subidy.age".publicKeys = [ luca ];
  "cloudflared-token.age".publicKeys = [ luca oracle ];
  "webhook-secret.age".publicKeys = [ luca oracle ];
  "mc-forwarding-secret.age".publicKeys = [ luca oracle ];
  "luckperms-db-password.age".publicKeys = [ luca oracle ];
}
