# Wrapper um das inoffizielle Linux-Build (k3d3/claude-desktop-linux-flake).
# Das Flake nutzt noch `nodePackages.asar`, das in nixpkgs entfernt wurde -> durch `asar` ersetzen.
{ pkgs, inputs }:
let
  system = pkgs.stdenv.hostPlatform.system;
  upstream = inputs.claude-desktop.packages.${system};
  claude-desktop = upstream.claude-desktop.override {
    nodePackages = { inherit (pkgs) asar; };
  };
in
pkgs.buildFHSEnv {
  name = "claude-desktop";
  targetPkgs = p: with p; [ docker glibc openssl nodejs uv ];
  runScript = "${claude-desktop}/bin/claude-desktop";
  extraInstallCommands = ''
    mkdir -p $out/share/applications $out/share/icons
    cp ${claude-desktop}/share/applications/claude.desktop $out/share/applications/
    cp -r ${claude-desktop}/share/icons/* $out/share/icons/
  '';
}
