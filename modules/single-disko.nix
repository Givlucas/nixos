{inputs, ... }:
{
  flake.nixosModules.single-disko = ({ config, lib , utils, ... }:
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
      persistDir = lib.mkOption {
        type = lib.types.str;
        default = "/persist";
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
                    mountpoint = cfg.persistDir;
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
      boot.loader.systemd-boot.enable = true; # TODO: so weird but these two lines need to be paired. I guess the systemd settings uses the grub devices setting? Need to make this more clean. Looks like "nodev" is a setting. Wonder what we need to do to break up this module. I don't like this needing to live here. Ideally this module is agnostic to what bootloader you are using? Systemd boot loader is UEFI only so maybe we don't need to set device @ all?

      boot.initrd.systemd = {
        enable = true; # Default in 26.05
        services.wipe-root = {
          # Specify dependencies explicitly
          unitConfig.DefaultDependencies = false;
          # The script needs to run to completion before this service is done
          serviceConfig.Type = "oneshot";
          # This service is required for boot to succeed
          wantedBy = [ "initrd.target" ];
          # Should complete before any file systems are mounted
          before = [ "sysroot.mount" ];

          # Wait for the disk to appear
          requires = [ "${utils.escapeSystemdPath cfg.device}.device" ];
          after = [
            "${utils.escapeSystemdPath cfg.device}.device"
            # Allow hibernation to resume before trying to alter any data
            "local-fs-pre.target"
          ];

          script = ''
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
        };
      };

      # Persist essential system state
      environment.persistence.${cfg.persistDir} = {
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

      fileSystems.${cfg.persistDir}.neededForBoot = true;

      # Ensure persist directory exists and has correct permissions
      systemd.tmpfiles.rules = [
        "d ${cfg.persistDir} 0755 root root -"
        "d ${cfg.persistDir}/home 0755 root root -"
      ];

    };
  });
}
