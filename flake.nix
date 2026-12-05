{
  description = "My personal nixOS configs & modules";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/release-26.05"; # TODO: Since its falling on 26.05 should we swap back to 25.11? Seems to some sort of device failure? That will break alot of our settings though. Probably best to figure out what is breaking
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:denful/import-tree";

    nixos-wsl = {
      url = "github:nix-community/NixOS-WSL/main";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    personal-utils-mono = {
      url = "github:Givlucas/personal-utils-mono";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    disko = {
      url = "github:nix-community/disko";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    impermanence = {
      url = "github:nix-community/impermanence";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    
    
  };

  outputs = inputs@{ flake-parts, import-tree, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      imports = [(import-tree ./modules)] ++ [inputs.home-manager.flakeModules.home-manager];
    };
}
