{ inputs, self, ... } :
{
  flake.nixosModules.accounts = ({ pkgs, lib, config, ... } :
    let cfg = config.accounts; in
  {
    imports = [
      self.nixosModules.home-manager-global
    ];

    options.accounts = {
      accounts = lib.mkOption {
        type = lib.types.attrsOf (lib.types.submodule {
          options = {
            
            extraGroups = lib.mkOption {
              type = lib.types.listOf lib.types.str;
              default = [];
            };

            homeModules = lib.mkOption {
              type = lib.types.listOf lib.types.attrs;
              default = [];
            };

            persistence = lib.mkOption {
              type = lib.types.submodule {
                options = {
                  directories = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [];
                  };
                  files = lib.mkOption {
                    type = lib.types.listOf lib.types.str;
                    default = [];
                  };
                }; 
              };
            };
          };
        });
      };
      persistDir = lib.mkOption {
        type = lib.types.str;
      };
    };

    config = {

      users.users = lib.attrsets.mapAttrs (name: value: {
        isNormalUser = true;
        extraGroups = [ "dialout" "plugdev" "docker" "libvirtd" "legacy-nvidia" ] ++ value.extraGroups;
        useDefaultShell = true;
        hashedPasswordFile = "${cfg.persistDir}/secrets/${name}-password";
        initialPassword = "passwd"; # TODO: This throws a warning but works as it should. Need to verify how this latching is working.
      }) cfg.accounts;

      home-manager.users = lib.attrsets.mapAttrs (name: value: {
        imports = [ ] ++ value.homeModules;
        home.homeDirectory = "/home/${name}";
        home.stateVersion = "26.05"; # Did you read the comment?
      }) cfg.accounts;

      environment.persistence.${cfg.persistDir}.users = lib.attrsets.mapAttrs (name: value: {
        # TODO: Works but massive unspecified coupling here between this and single-disko. Where does "environtment.persistence" come from? Right now this will fail without a module that sets up impermence module, but we don't want to import this into single-disko or vice versa. Kinda specified via the cfg.accounts.persitDir var but is that enough??? Can't import here either because other wise every module that needs to update enviroment.persistence will need to import single-disko which will break. Asserstions?
        # https://nlewo.github.io/nixos-manual-sphinx/development/assertions.xml.html
        # https://carpenike.github.io/nix-config/adr/010-cross-module-dependency-patterns/
        # or alternatively do some sort of function thing to generate a nixos module idk
        # actually use the home manager module for persistence. I think this solves all of our problems neatly
        directories = [
          "Downloads"
          ".local"
          ".ssh"
          ".gnupg"
        ] ++ value.persistence.directories;
        files = [ ] ++ value.persistence.files;
      }) cfg.accounts;
    };
  });
}
