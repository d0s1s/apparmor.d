{
  description = "Full set of AppArmor profiles adapted for NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
  };

  outputs = { self, nixpkgs }:
    let
      system = "x86_64-linux";
      pkgs = nixpkgs.legacyPackages.${system};
      apparmor-d-pkg = pkgs.callPackage ./default.nix {};
    in {
      packages.${system} = {
        default = apparmor-d-pkg;
        apparmor-d = apparmor-d-pkg;
      };

      nixosModules.default = { config, lib, ... }:
        let
          cfg = config.services.apparmor-d;
          profileDir = "${apparmor-d-pkg}/etc/apparmor.d";
          allProfiles = builtins.attrNames (
            lib.filterAttrs (_: type: type == "regular") (builtins.readDir profileDir)
          );
          selectedProfiles =
            if cfg.profiles == [ ] then allProfiles
            else builtins.filter (p: builtins.elem p cfg.profiles) allProfiles;
          complainProfiles = builtins.filter (p: !(builtins.elem p cfg.enforce)) selectedProfiles;
          enforceProfiles = builtins.filter (p: builtins.elem p cfg.enforce) selectedProfiles;
        in {
          options.services.apparmor-d = {
            enable = lib.mkEnableOption "roddhjav/apparmor.d profiles for NixOS";
            profiles = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "Whitelist of profiles to load (empty loads all ~813 profiles).";
            };
            enforce = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "List of clean profiles to switch from complain to enforce mode.";
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ apparmor-d-pkg ];
            security.apparmor = {
              enable = true;
              packages = [ apparmor-d-pkg ];
        includes."abstractions/base" = "/nix/store/** r,\n/nix/store/**.so* mr,";
        includes."local/NetworkManager" = "/nix/store/*-nftables-*/bin/nft ix,\n/nix/store/*-openresolv-*/bin/resolvconf ix,\n/dev/tty rw,\n/att/NetworkManager/run/nscd/socket rw,";
            };

            # Carga rápida en lote con caché persistente en /var/cache/apparmor
            systemd.services.apparmor = {
              before = [ "sysinit.target" ];
              serviceConfig = {
                StateDirectory = "apparmor";
                CacheDirectory = "apparmor";
            ReadWritePaths = [ "/var/cache/apparmor" ];
                ExecStart = lib.mkAfter [
                  "${pkgs.writeShellScript "load-apparmor-d" ''
                    mkdir -p /var/cache/apparmor
                    ${lib.optionalString (complainProfiles != [ ]) ''
                      ${pkgs.apparmor-parser}/bin/apparmor_parser --config-file /dev/null -I /etc/apparmor.d -I ${profileDir} -I ${pkgs.apparmor-profiles}/etc/apparmor.d --replace --write-cache --create-cache-dir --cache-loc /var/cache/apparmor \
                        ${lib.concatMapStringsSep " " (p: "${profileDir}/${p}") complainProfiles}
                    ''}
                    ${lib.optionalString (enforceProfiles != [ ]) ''
                      ${pkgs.apparmor-parser}/bin/apparmor_parser --config-file /dev/null -I /etc/apparmor.d -I ${profileDir} -I ${pkgs.apparmor-profiles}/etc/apparmor.d --replace --write-cache --create-cache-dir --cache-loc /var/cache/apparmor \
                        $(for p in ${lib.concatStringsSep " " enforceProfiles}; do sed -E "s/\\bcomplain\\b//g; s/flags=\\(\\s*,/flags=(/g; s/,\\s*\\)/)/g; s/flags=\\(\\s*\\)//g" "${profileDir}/$p" > "/tmp/$p"; echo "/tmp/$p"; done)
                    ''}
                  ''}"
                ];
              };
            };
          };
        };
    };
}
