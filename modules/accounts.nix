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
          };
        });
      };
    };

    config = {

      users.users = lib.attrsets.mapAttrs (name: value: {
        isNormalUser = true;
        extraGroups = [ "dialout" "plugdev" "docker" "libvirtd" "legacy-nvidia" ] ++ cfg.accounts.${name}.extraGroups;
        useDefaultShell = true;
        hashedPasswordFile = "/persist/secrets/${name}-password";
        initialPassword = "passwd"; # TODO: This throws a warning but works as it should. Need to verify how this latching is working.
      }) cfg.accounts;

      home-manager.users = lib.attrsets.mapAttrs (name: value: {
        imports = [
          self.homeModules.helix
          # self.homeModules.git
        ] ++ cfg.accounts.${name}.homeModules;
        home.homeDirectory = "/home/${name}";
        home.stateVersion = "26.05"; # Did you read the comment?

        # git.user.name = "Lucas";
        # git.user.email = "lucas.givens@tutamail.com";
        # git.identityFile = "~/.ssh/github";
      }) cfg.accounts;
    };
  });
}
