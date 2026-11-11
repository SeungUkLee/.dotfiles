{
  description = "dotfiles";

  inputs = {
    # Use `github:NixOS/nixpkgs/nixpkgs-26.05-darwin` to use Nixpkgs 26.05.
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    # Use `github:nix-darwin/nix-darwin/nix-darwin-26.05` to use Nixpkgs 26.05.
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    nix-homebrew = {
      url = "github:zhaofengli/nix-homebrew"; 
    };
  };

  outputs = inputs@{ self, nix-darwin, nix-homebrew, home-manager, nixpkgs }: 
    let
      homeManagerPath = ./modules;
      mac = {
        user = "seunguk";
        hostname = "mac";
        platform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU
        homeDir = "/Users/seunguk";
        dotfilesDir = "/Users/seunguk/.dotfiles"; # symlinked by rebuild.sh; used by mkOutOfStoreSymlink
      };
    in
  {
    darwinConfigurations."${mac.hostname}" = nix-darwin.lib.darwinSystem {
      specialArgs = { 
        inherit (mac) user platform homeDir dotfilesDir;
        inherit homeManagerPath; 
      };
      modules = [
        ./hosts/darwin
        nix-homebrew.darwinModules.nix-homebrew
        home-manager.darwinModules.home-manager
      ];
    };
  };
}
