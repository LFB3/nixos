{ lib, rustPlatform, fetchFromGitHub, pkg-config, wrapGAppsHook4
, gtk4, gtk4-layer-shell, glib, libadwaita }:

rustPlatform.buildRustPackage rec {
  pname = "tobii-linux";
  version = "0.8.0";

  src = fetchFromGitHub {
    owner = "Tropaion";
    repo = "Tobii_Linux";
    rev = "v${version}";
    hash = "sha256-ALfrV5BokWLJnAUTKzeFuMq8q/FZzsUsPM0MACJLYbo=";
  };

  cargoHash = "sha256-yYV+PFbxquOP65yd88/qsK24WkNvDZLffQkz+bSdHOE=";

  cargoBuildFlags = [ "-p" "tobii-cli" "-p" "tobii-gtk" ];
  doCheck = false;

  nativeBuildInputs = [ pkg-config wrapGAppsHook4 ];
  buildInputs = [ gtk4 gtk4-layer-shell glib libadwaita ];

  postInstall = ''
    install -Dm644 assets/com.tobiilinux.Configuration.desktop \
      $out/share/applications/com.tobiilinux.Configuration.desktop
    install -Dm644 assets/com.tobiilinux.Configuration.svg \
      $out/share/icons/hicolor/scalable/apps/com.tobiilinux.Configuration.svg
    install -Dm644 assets/60-tobii.rules $out/lib/udev/rules.d/60-tobii.rules
  '';

  meta = {
    description = "Tobii Eye Tracker 5 runtime and GTK4 app for Linux";
    homepage = "https://github.com/Tropaion/Tobii_Linux";
    license = lib.licenses.gpl3Only;
    platforms = [ "x86_64-linux" ];
    mainProgram = "tobii-gtk";
  };
}
