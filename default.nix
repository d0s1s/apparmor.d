{ pkgs ? import <nixpkgs> {} }:

pkgs.buildGoModule {
  pname = "apparmor.d";
  version = "unstable-nix";
  src = ./.;
  vendorHash = "sha256-aGqnmqCnp3uhbO93P2iFU5BEQMZAFnWfnwpGUM9pF/0=";
  nativeBuildInputs = [ pkgs.apparmor-parser ];
  subPackages = [ "cmd/prebuild" "cmd/aa-mode" "cmd/aa-log" ];

  postPatch = ''
    rm -f apparmor.d/groups/flatpak/flatpak-session-helper-app
  '';

  postInstall = ''
    mkdir -p $out/etc/apparmor.d
    DISTRIBUTION=arch $out/bin/prebuild --abi 5 --buildir .build
    cp -r .build/apparmor.d/abstractions $out/etc/apparmor.d/
    cp -r .build/apparmor.d/tunables $out/etc/apparmor.d/
    find .build/apparmor.d -maxdepth 2 -type f -exec cp {} $out/etc/apparmor.d/ \;
    rm -f $out/etc/apparmor.d/hostname
    find $out/etc/apparmor.d -maxdepth 1 -type f -exec sed -i -E \
      "s|^(profile [^\{]+flags=\()([^\)]+)\)|\1complain,\2)|g; s|^(profile [^\{]+)\{|\1 flags=(complain) {|g" {} +
  '';
}
