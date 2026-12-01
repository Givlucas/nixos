# TODO: This still needs to set impermance up now that we have our btrfs set up

{inputs, ... }:
{
  flake.nixosModules.single-disko = ({ config, lib ,... }:
    let
      cfg = config.single-disko;
    in
  {
    imports = [
      inputs.disko.nixosModules.disko
      inputs.impermanence.nixosModules.impermanence
    ];

    options.single-disko = {
      device = lib.mkOption {
        type = lib.types.str;
      };
    };

    config = {
      disko.devices.disk.main = {
        device = cfg.device;
        type = "disk";
        content = {
          type = "gpt";
          partitions = {
            ESP = {
              type = "EF00";
              size = "500M";
              content = {
                type = "filesystem";
                format = "vfat";
                mountpoint = "/boot";
                mountOptions = [ "umask=0077" ];
              };
            };

            btrfs = {
              size = "100%";
              content = {
                type = "btrfs";
                extraArgs = [ "-f" ];
                subvolumes = {
                  "@root" = {
                    mountpoint = "/";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "@nix" = {
                    mountpoint = "/nix";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "@persist" = {
                    mountpoint = "/persist";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                  "@snapshots" = {
                    mountpoint = "/.snapshots";
                    mountOptions = [ "compress=zstd" "noatime" ];
                  };
                };
              };
            };
          };
        };
      };

      # Boot loader configuration
      boot.loader.grub.devices = [ cfg.device ];

      # Wipe root on boot using a btrfs snapshot
      boot.initrd.postDeviceCommands = lib.mkAfter ''
        mkdir -p /mnt
        mount -o subvol=/ /dev/disk/by-partlabel/disk-main-btrfs /mnt

        if [[ -e /mnt/@root ]]; then
          mkdir -p /mnt/@snapshots
          timestamp=$(date --date="@$(stat -c %Y /mnt/@root)" "+%Y-%m-%d_%H:%M:%S")
          mv /mnt/@root "/mnt/@snapshots/$timestamp"
        fi

        btrfs subvolume create /mnt/@root
        umount /mnt
      '';

      # Persist essential system state
      environment.persistence."/persist" = {
        hideMounts = true;
        directories = [
          "/etc/nixos"
          "/etc/NetworkManager/system-connections"
          "/var/log"
          "/var/lib/nixos"
          "/var/lib/systemd/coredump"
          "/var/lib/NetworkManager"
          "/var/lib/geoclue"  # Location cache for automatic timezone
          { directory = "/var/lib/docker"; mode = "0710"; }
          { directory = "/var/lib/libvirt"; mode = "0755"; }
        ];
        files = [
          "/etc/machine-id"
          "/etc/localtime"  # Timezone set by automatic-timezoned
          "/etc/ssh/ssh_host_ed25519_key"
          "/etc/ssh/ssh_host_ed25519_key.pub"
          "/etc/ssh/ssh_host_rsa_key"
          "/etc/ssh/ssh_host_rsa_key.pub"
        ];
      };

      fileSystems."/persist".neededForBoot = true;

      # Ensure persist directory exists and has correct permissions
      systemd.tmpfiles.rules = [
        "d ${cfg.persistDir} 0755 root root -"
        "d ${cfg.persistDir}/home 0755 root root -"
      ];

    };
  });
}
