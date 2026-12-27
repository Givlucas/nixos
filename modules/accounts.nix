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
        type = lib.types.attrs; # TODO: Use submodules here for further typing. We are going to want to add some sub-options here to make this fully configurable while providing standard defaults ( like git, etc) https://nlewo.github.io/nixos-manual-sphinx/development/option-types.xml.html#submodule
      };
    };

    config = {

      users.users = lib.attrsets.mapAttrs (name: value: {
        isNormalUser = true;
        extraGroups = [ "wheel" "dialout" "plugdev" "docker" "libvirtd" "legacy-nvidia" ];
        useDefaultShell = true;
        hashedPasswordFile = "/persist/secrets/${name}-password";
        initialPassword = "passwd"; # TODO: This throws a warning but works as it should. Need to verify how this latching is working.
      }) cfg.accounts;

      home-manager.users = lib.attrsets.mapAttrs (name: value: {
        imports = [
          self.homeModules.helix
          # self.homeModules.git
        ];
        home.homeDirectory = "/home/${name}";
        home.stateVersion = "26.05"; # Did you read the comment?

        # git.user.name = "Lucas";
        # git.user.email = "lucas.givens@tutamail.com";
        # git.identityFile = "~/.ssh/github";
      }) cfg.accounts;
    };
  });
}
