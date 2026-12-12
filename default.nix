{ pkgs ? import <nixpkgs> {} }:

let
  incompatibleProfiles = [
    "bitwarden" "claude" "claude-desktop" "discord" "element-desktop"
    "freetube" "labwc" "linuxqq" "mono-sgen" "openbox" "protonmail"
    "session-desktop" "signal-desktop" "spotify" "sudo" "sudo-rs"
    "superproductivity" "su-rs" "torsocks" "vesktop" "wechat"
    "wechat-appimage" "wechat-universal" "xinit"
  ];
in
pkgs.buildGoModule {
  pname = "apparmor.d";
  version = "unstable-nix";
  src = ./.;
  vendorHash = "sha256-aGqnmqCnp3uhbO93P2iFU5BEQMZAFnWfnwpGUM9pF/0=";
  subPackages = [ "cmd/prebuild" "cmd/aa-mode" "cmd/aa-log" ];

  postPatch = ''
    rm -f apparmor.d/groups/flatpak/flatpak-session-helper-app
  '';

  postInstall = ''
    mkdir -p $out/etc/apparmor.d
    DISTRIBUTION=arch $out/bin/prebuild --abi 5 --buildir .build
    cp -r .build/apparmor.d/abstractions $out/etc/apparmor.d/
    cp -r .build/apparmor.d/tunables $out/etc/apparmor.d/
    find .build/apparmor.d -type f -not -path "*/abstractions/*" -not -path "*/tunables/*" -exec cp {} $out/etc/apparmor.d/ \;

    # Eliminamos perfiles incompatibles con NixOS o conflictos de parser
    rm -f $out/etc/apparmor.d/hostname
    for p in ${toString incompatibleProfiles}; do
      rm -f "$out/etc/apparmor.d/$p"
    done

    # Eliminamos fragmentos auxiliares sueltos que no son perfiles completos
    for f in $out/etc/apparmor.d/*; do
      if [ -f "$f" ] && ! grep -q "^profile " "$f"; then
        rm -f "$f"
      fi
    done
  '';
}
