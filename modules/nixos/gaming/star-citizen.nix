{ pkgs, lib, ... }:
let
  lug-helper = pkgs.stdenv.mkDerivation rec {
    pname = "lug-helper";
    version = "unstable";
    src = pkgs.fetchFromGitHub {
      owner = "starcitizen-lug";
      repo = "lug-helper";
      rev = "3617fb5eb08644f711642ea6f03af30668089ced";
      # Update: git ls-remote + nix run nixpkgs#nix-prefetch-github -- starcitizen-lug lug-helper --rev <commit>
      hash = "sha256-f8m7RUlE/YoAt+y4Vsuf9zdUL5UdUdEOx0MLn2CqAuU=";
    };

    nativeBuildInputs = [ pkgs.makeWrapper ];

    installPhase = ''
      runHook preInstall
      mkdir -p $out/bin
      script=$(find . -maxdepth 2 \( -name 'lug-helper*.sh' -o -name 'lug-helper' \) | head -n1)
      cp "$script" $out/bin/lug-helper
      chmod +x $out/bin/lug-helper
      wrapProgram $out/bin/lug-helper \
        --prefix PATH : ${lib.makeBinPath [
          pkgs.wineWow64Packages.stagingFull
          pkgs.winetricks
          pkgs.zenity
          pkgs.curl
          pkgs.cabextract
        ]}
      runHook postInstall
    '';
  };
in {
  environment.systemPackages = with pkgs; [
    wineWow64Packages.stagingFull
    winetricks
    zenity
    lutris
    lug-helper
  ];
}