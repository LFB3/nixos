# Auto-Deploy per GitHub-Webhook: Push auf main -> POST https://vm.lucafb.net/hooks/deploy
# -> webhook (nur localhost:9000, erreichbar über den Cloudflare Tunnel) prüft die HMAC-Signatur
# und startet nixos-upgrade.service (zieht github:LFB3/nixos und aktiviert die Config).
# Secret-Datei: secrets/webhook-secret.age mit dem Inhalt  GITHUB_WEBHOOK_SECRET=<zufälliger String>
# Cloudflare-Dashboard: Public Hostname vm.lucafb.net -> HTTP -> localhost:9000
{ config, pkgs, inputs, ... }:
let
  trigger = pkgs.writeShellScript "trigger-upgrade" ''
    exec /run/wrappers/bin/sudo ${pkgs.systemd}/bin/systemctl start --no-block nixos-upgrade.service
  '';

  # Go-Template (webhook -template): das Secret kommt aus der Umgebung, nicht in den Nix-Store.
  hooks = pkgs.writeText "hooks.json.tmpl" ''
    [
      {
        "id": "deploy",
        "execute-command": "${trigger}",
        "command-working-directory": "/",
        "trigger-rule": {
          "and": [
            {
              "match": {
                "type": "payload-hmac-sha256",
                "secret": "{{ getenv "GITHUB_WEBHOOK_SECRET" }}",
                "parameter": { "source": "header", "name": "X-Hub-Signature-256" }
              }
            },
            {
              "match": {
                "type": "value",
                "value": "refs/heads/main",
                "parameter": { "source": "payload", "name": "ref" }
              }
            }
          ]
        }
      }
    ]
  '';
in
{
  imports = [ inputs.agenix.nixosModules.default ];

  age.secrets.webhook-secret.file = ../../../secrets/webhook-secret.age;

  users.users.webhook = { isSystemUser = true; group = "webhook"; };
  users.groups.webhook = { };

  # webhook darf genau diesen einen Dienst starten, sonst nichts.
  security.sudo.extraRules = [{
    users = [ "webhook" ];
    commands = [{
      command = "${pkgs.systemd}/bin/systemctl start --no-block nixos-upgrade.service";
      options = [ "NOPASSWD" ];
    }];
  }];

  systemd.services.webhook = {
    description = "GitHub-Webhook-Empfänger (Auto-Deploy)";
    wantedBy = [ "multi-user.target" ];
    after = [ "network.target" ];
    serviceConfig = {
      ExecStart = "${pkgs.webhook}/bin/webhook -hooks ${hooks} -template -ip 127.0.0.1 -port 9000 -verbose";
      EnvironmentFile = config.age.secrets.webhook-secret.path;
      User = "webhook";
      Group = "webhook";
      Restart = "on-failure";
      RestartSec = 5;
      # sudo braucht setuid -> NoNewPrivileges bewusst nicht gesetzt
      ProtectHome = true;
      PrivateTmp = true;
    };
  };

  # Der Pull-Timer ist nur noch Fallback (falls ein Webhook verloren geht): täglich statt alle 5 Min.
  system.autoUpgrade.dates = "daily";
}
