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
    # `nix flake init -t ~/.dotfiles#<name>` copies a project starter (see _docs/project-envs.md)
    templates = {
      haskell = {
        path = ./templates/haskell;
        description = "Haskell: GHC, cabal, HLS, fourmolu, hlint via nixpkgs haskellPackages";
      };
    };

    # Shared Haskell toolchain for other people's (non-Nix) projects: `hs-use` writes
    # an untracked `.envrc` with `use flake ~/.dotfiles#haskell`. Only tools come from
    # Nix; cabal resolves Hackage deps itself (like upstream CI), cached in ~/.cabal/store.
    # GHC and HLS come from the same package set `hp`, so HLS always matches GHC.
    # The other tools don't depend on the project's GHC, so they always come from the
    # default set (prebuilt in the cache; no rebuild per GHC).
    # Another GHC: add e.g. `haskell-ghc96 = mkHaskellShell pkgs.haskell.packages.ghc96;`
    devShells.${mac.platform} =
      let
        pkgs = nixpkgs.legacyPackages.${mac.platform};
        tools = pkgs.haskellPackages;
        mkHaskellShell = hp: pkgs.mkShell {
          packages = [
            hp.ghc
            hp.haskell-language-server
          ] ++ (with tools; [
            cabal-install
            ghcid
            fourmolu
            hlint
            hpack
            implicit-hie # gen-hie > hie.yaml, when HLS's implicit cradle fails
          ]) ++ (with pkgs; [
            # C libraries common Hackage packages link against
            pkg-config
            zlib
          ]);
        };
      in
      {
        haskell = mkHaskellShell pkgs.haskellPackages;
        # For projects whose deps don't fit the default GHC under HLS, e.g.
        # singletons-base 3.4 (GHC 9.10) has a Custom Setup needing Cabal < 3.13,
        # which HLS's `cabal repl --with-repl` (needs Cabal >= 3.15) rejects.
        haskell-ghc912 = mkHaskellShell pkgs.haskell.packages.ghc912;
      };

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
