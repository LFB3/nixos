{ pkgs, lib, ... }:
let
  lug-helper = pkgs.stdenv.mkDerivation rec {
    pname = "lug-helper";
    version = "unstable";
    src = pkgs.fetchFromGitHub {
      owner = "starcitizen-lug";
      repo = "lug-helper";
      rev = "main";
      # Beim ersten Build meckert Nix und zeigt dir den korrekten Hash an.
      hash = "1pglm7iw45135xi1dxga484fs8aa2q4h66hy6ia9vk61vcm1djbr";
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
          pkgs.wineWowPackages.stagingFull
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
    wineWowPackages.stagingFull
    winetricks
    zenity
    lutris
    lug-helper
  ];
}