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

        # Racket packages that are not in the distribution. nixpkgs can't bundle Racket
        # packages and the installation scope is the read-only store, so they go to the
        # user scope (<addon-dir>/<version>/pkgs, shared by every dir on the same Racket
        # version). This list is the source of truth; `rkt-setup` installs it.
        # Check a name before adding: `raco pkg catalog-show <name>`.
        racketPkgs = [
          "sicp"              # #lang sicp
          "racket-langserver" # LSP for nvim and Zed
          # "pie"             # The Little Typer
          # "beautiful-racket"
        ];
        # Changes when the list or the Racket version changes, so the shellHook notices.
        racketStamp = ".dotfiles-pkgs-"
          + builtins.substring 0 12 (builtins.hashString "sha256"
              (pkgs.racket.version + " " + builtins.concatStringsSep " " racketPkgs));
        rkt-setup = pkgs.writeShellApplication {
          name = "rkt-setup";
          runtimeInputs = [ pkgs.racket pkgs.coreutils ];
          text = ''
            dir=$(racket -e "(display (build-path (find-system-path 'addon-dir) (version)))")
            echo "rkt-setup: installing into $dir (user scope): ${toString racketPkgs}"
            raco pkg install --scope user --auto --skip-installed --batch ${toString racketPkgs}
            mkdir -p "$dir"
            rm -f "$dir"/.dotfiles-pkgs-*
            touch "$dir/${racketStamp}"
            echo "rkt-setup: done"
          '';
        };
        # A cloned repo or paper implementation declares its own deps in info.rkt
        # (`deps`, `build-deps`). Installs them into the current user scope (shared, or
        # ./.racket after `rkt-use --isolated`). Doesn't `raco pkg install --link` the
        # repo itself: the link outlives a deleted clone and collides on collection names.
        rkt-deps = pkgs.writeShellApplication {
          name = "rkt-deps";
          runtimeInputs = [ pkgs.racket ];
          text = ''
            case "''${1:-}" in
              ""|-n) ;;
              *) echo "usage: rkt-deps [-n]   (-n: only list the deps; run in the repo)" >&2; exit 1 ;;
            esac
            # Command substitution (not < <(...)) so a failing script stops here.
            out=$(racket ${./lib/rkt-deps.rkt} "$PWD")
            deps=()
            [ -z "$out" ] || mapfile -t deps <<< "$out"
            if [ ''${#deps[@]} -eq 0 ]; then
              echo "rkt-deps: no deps outside this repo in any info.rkt"
              exit 0
            fi
            echo "rkt-deps: ''${deps[*]}"
            [ "''${1:-}" = -n ] && exit 0
            # Already-installed deps (any scope) are filtered out by the script.
            raco pkg install --scope user --auto --skip-installed --batch "''${deps[@]}"
          '';
        };
        racketShell = pkgs.mkShell {
          packages = [
            pkgs.racket
            rkt-setup
            rkt-deps
            # Chez Scheme (`scheme`, `petite`): miniKanren, nanopass and other repos
            # written in plain Scheme rather than Racket.
            pkgs.chez
          ];
          # Only a file check (no racket startup, no network): direnv stays fast.
          # Mirrors Racket's addon-dir: PLTADDONDIR, else $XDG_DATA_HOME/racket.
          shellHook = ''
            if [ ! -e "''${PLTADDONDIR:-''${XDG_DATA_HOME:-$HOME/.local/share}/racket}/${pkgs.racket.version}/${racketStamp}" ]; then
              echo "racket: declared packages (${toString racketPkgs}) not installed for ${pkgs.racket.version} -> run rkt-setup" >&2
            fi
          '';
        };
      in
      {
        haskell = mkHaskellShell pkgs.haskellPackages;
        # For projects whose deps don't fit the default GHC under HLS, e.g.
        # singletons-base 3.4 (GHC 9.10) has a Custom Setup needing Cabal < 3.13,
        # which HLS's `cabal repl --with-repl` (needs Cabal >= 3.15) rejects.
        haskell-ghc912 = mkHaskellShell pkgs.haskell.packages.ghc912;

        # Racket for study (PLT, EOPL, SICP, macros): `rkt-use` writes `.envrc` with
        # `use flake ~/.dotfiles#racket`. The full distribution already has eopl, plai,
        # redex, typed-racket, syntax/parse and macro-debugger. Its DrRacket (a bare
        # binary, not a .app on macOS) is unused: editing is nvim/Zed, macro stepping is
        # macro-debugger/stepper-text in the REPL. Not racket-minimal: racket-langserver
        # pulls drracket-tool-lib and gui-lib anyway, and the libraries above would
        # become raco installs.
        racket = racketShell;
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
