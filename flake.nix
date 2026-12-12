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
        in {
          options.services.apparmor-d = {
            enable = lib.mkEnableOption "roddhjav/apparmor.d profiles for NixOS";
            state = lib.mkOption {
              type = lib.types.enum [ "complain" "enforce" ];
              default = "complain";
              description = "Default state for loaded profiles.";
            };
            profiles = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [ ];
              description = "Optional whitelist of profile names to load (empty loads all).";
            };
          };

          config = lib.mkIf cfg.enable {
            environment.systemPackages = [ apparmor-d-pkg ];
            security.apparmor = {
              enable = true;
              packages = [ apparmor-d-pkg ];
              policies = builtins.listToAttrs (map (name: {
                inherit name;
                value = {
                  state = cfg.state;
                  path = "${profileDir}/${name}";
                };
              }) selectedProfiles);
            };
          };
        };
    };
}
