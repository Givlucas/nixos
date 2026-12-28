{inputs, self, ...}: {
  flake.nixosConfigurations.hp-probook = inputs.nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    modules = [
      self.nixosModules.system-utils
      self.nixosModules.nix-commands
      self.nixosModules.legacy-nvidia
      self.nixosModules.network-manager
      ({config, lib, pkgs, modulesPath, ...} : {
        imports = [
          self.nixosModules.accounts
          self.nixosModules.single-disko
        ];

        accounts.persistDir = config.single-disko.persistDir;
        accounts.accounts.lucas = {
          extraGroups = [ "wheel" ];
          homeModules = [
            {
              imports = [
                self.homeModules.git
                self.homeModules.helix
              ];

              git.user.name = "Lucas";
              git.user.email = "lucas.givens@tutamail.com";
              git.identityFile = "~/.ssh/github";
            }
          ];
        };

        # Hardware specific config
        single-disko.device = "/dev/nvme0n1";

        boot.initrd.availableKernelModules = [ "xhci_pci" "ahci" "nvme" "usb_storage" "sd_mod" "rtsx_pci_sdmmc" ];
        boot.initrd.kernelModules = [ ];
        boot.kernelModules = [ "kvm-intel" "iwlwifi" ];
        boot.extraModulePackages = [ ];
        hardware.enableAllFirmware = true;

        nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
        hardware.cpu.intel.updateMicrocode = lib.mkDefault config.hardware.enableRedistributableFirmware;

        # This value determines the NixOS release from which the default
        # settings for stateful data, like file locations and database versions
        # on your system were taken. It's perfectly fine and recommended to leave
        # this value at the release version of the first install of this system.
        # Before changing this value read the documentation for this option
        # (e.g. man configuration.nix or on https://nixos.org/nixos/options.html).
        system.stateVersion = "26.05"; # Did you read the comment?
      })
    ];
  };
}
