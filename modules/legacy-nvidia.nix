{ ... } :
{
  flake.nixosModules.legacy-nvidia = ({ ... } :
  {
    hardware.graphics.enable = true;
    services.xserver.videoDrivers = [ "nvidia" ];
    hardware.nvidia.branch = "legacy_580";
    hardware.nvidia.open = false;
    nixpkgs.config.allowUnfree = true;
  });
}
