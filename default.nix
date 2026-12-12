{ pkgs ? import <nixpkgs> {} }:

let
  incompatibleProfiles = [
    "bitwarden" "claude" "claude-desktop" "discord" "element-desktop"
    "freetube" "labwc" "linuxqq" "mono-sgen" "openbox" "protonmail"
    "session-desktop" "signal-desktop" "spotify" "su" "sudo" "sudo-rs"
    "superproductivity" "su-rs" "torsocks" "vesktop" "wechat"
    "wechat-appimage" "wechat-universal" "xinit"
    "baloorunner" "child-open-any" "code" "code-extensions" "code-shells"
    "cron" "dbus-session" "dbus-system" "editor" "gio-launch-desktop"
    "gnome-calculator-search-provider" "kstart" "makepkg" "mullvad-gui"
    "open" "pacman" "pkexec" "shell" "systemd-cat" "systemd-homed"
    "systemd-run" "umu-bwrap" "xdg-email" "xdg-open"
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
    cp -r .build/apparmor.d/mappings $out/etc/apparmor.d/
    mkdir -p $out/etc/apparmor.d/abi && cp -r ${pkgs.apparmor-profiles}/etc/apparmor.d/abi/* $out/etc/apparmor.d/abi/ && ([ -f $out/etc/apparmor.d/abi/5.0 ] || cp $out/etc/apparmor.d/abi/4.0 $out/etc/apparmor.d/abi/5.0) && chmod -R u+w $out/etc/apparmor.d/abi
    find .build/apparmor.d -type f -not -path "*/abstractions/*" -not -path "*/tunables/*" -not -path "*/mappings/*" -exec cp {} $out/etc/apparmor.d/ \;

    rm -f $out/etc/apparmor.d/hostname
    for p in ${toString incompatibleProfiles}; do
      rm -f "$out/etc/apparmor.d/$p"
      grep -rlE "^[[:space:]]*profile $p([^a-zA-Z0-9_-]|$)" "$out/etc/apparmor.d/" | xargs -r rm -f || true
    done

    for f in $out/etc/apparmor.d/*; do
      if [ -f "$f" ] && ! grep -q "^profile " "$f"; then
        rm -f "$f"
      fi
    done
    find $out/etc/apparmor.d -maxdepth 1 -type f -exec sed -i -E "/^profile /s|/\{,usr/\}\{s,\}bin/|{/,/usr/,/nix/store/*/,/run/current-system/sw/}{s,}bin/|g; /^profile /s|/\{,usr/\}bin/|{/,/usr/,/nix/store/*/,/run/current-system/sw/}bin/|g; /^profile /s|/\{,usr/\}sbin/|{/,/usr/,/nix/store/*/,/run/current-system/sw/}sbin/|g; /^profile /s|/\{,usr/\}libexec/|{/,/usr/,/nix/store/*/}libexec/|g" {} +
    $out/bin/aa-mode --no-reload -c $out/etc/apparmor.d
  '';
}
