{
  description = "Haskell project";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "aarch64-darwin" "x86_64-darwin" "aarch64-linux" "x86_64-linux" ];
      forAllSystems = f: nixpkgs.lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      # GHC, cabal, HLS all come from this one package set, so their versions always match.
      # Pin a GHC with e.g. `pkgs.haskell.packages.ghc910`.
      haskellPackagesFor = pkgs: pkgs.haskellPackages;

      # Package name = the single top-level *.cabal file's basename, so renaming
      # the .cabal file (hs-init does it) needs no edit here. Falls back to "app"
      # for hpack-only projects (package.yaml, no .cabal yet).
      lib = nixpkgs.lib;
      cabalFiles = builtins.filter (lib.hasSuffix ".cabal")
        (builtins.attrNames (builtins.readDir ./.));
      name = if cabalFiles == [ ] then "app" else lib.removeSuffix ".cabal" (builtins.head cabalFiles);
      projectFor = hp: hp.callCabal2nix name ./. { };
    in
    {
      packages = forAllSystems (pkgs: {
        default = projectFor (haskellPackagesFor pkgs);
      });

      devShells = forAllSystems (pkgs:
        let hp = haskellPackagesFor pkgs;
        in {
          default = hp.shellFor {
            # Library deps from the .cabal file are provided by nixpkgs (prebuilt, cached).
            packages = _: [ (projectFor hp) ];
            nativeBuildInputs = with hp; [
              cabal-install
              haskell-language-server
              ghcid
              fourmolu
              hlint
            ];
          };
        });
    };
}
