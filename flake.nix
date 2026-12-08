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
        user = "seunguklee";
        hostname = "mac";
        platform = "aarch64-darwin"; # use x86_64-darwin for Intel CPU
        homeDir = "/Users/seunguklee";
        dotfilesDir = "/Users/seunguklee/.dotfiles"; # symlinked by rebuild.sh; used by mkOutOfStoreSymlink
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

        # OCaml: one package set, so the compiler, ocaml-lsp, utop and every library
        # agree (a library built for another compiler fails with "inconsistent
        # assumptions"). Libraries go in buildInputs: findlib's setup hook puts them on
        # OCAMLPATH, which dune, ocamlfind, utop and ocaml-lsp read. All prebuilt in the
        # cache for the default set; ocaml-ng.ocamlPackages_4_14 is not (and its
        # ocaml-lsp is broken), so pre-5 code goes through `ml-use --opam` instead.
        # Check a name before adding: `nix eval nixpkgs#ocamlPackages.<name>.version`.
        ocp = pkgs.ocamlPackages;
        ocamlTools = (with ocp; [
          ocaml
          dune_3
          findlib    # ocamlfind; also sets OCAMLPATH from buildInputs
          utop
          ocaml-lsp  # ocamllsp, for nvim and Zed
          odoc
          menhir     # parser generator binary (menhirLib below is its runtime)
          ocamlbuild # pre-dune repos: _tags, myocamlbuild.ml
        ]) ++ [
          pkgs.ocamlformat # version may differ from a repo's .ocamlformat; only for own code
        ];
        ocamlLibs = with ocp; [
          # PL: parsing, pretty printing, binders, numbers, deriving
          menhirLib
          sedlex
          camlp-streams # Stream/Genlex, removed from the 5.x stdlib; old lecture/paper parsers
          ppxlib
          ppx_deriving  # [@@deriving show, eq, ord, map, ...]
          visitors      # Pottier's [@@deriving visitors] for ASTs
          pprint
          fix
          unionFind     # type inference (unification)
          bindlib       # binders, substitution
          zarith        # arbitrary precision integers / rationals
          ocamlgraph
          fmt
          logs
          cmdliner
          re
          yojson
          containers
          # Testing (CS3110: ounit2, qcheck, bisect_ppx)
          ounit2
          alcotest
          qcheck
          qcheck-alcotest
          ppx_expect
          ppx_inline_test
          bisect_ppx
          # Not mdx: it links a `logs` built without lwt, which clashes with utop's/eio's
          # (findlib: "Package logs has multiple definitions").
          # Real World OCaml (Jane Street)
          base
          stdio
          core
          core_unix
          ppx_jane
          async
          # OCaml 5: effect handlers, domains, lock-free structures
          domainslib    # Task pool over domains
          eio           # effects-based direct-style IO
          eio_main
          saturn        # lock-free queues/stacks
          kcas          # multi-word compare-and-set, STM
          domain-local-await
          dscheck       # model checker for lock-free code
          lwt           # monadic concurrency, to compare with effects
        ];
        ocamlShell = pkgs.mkShell {
          packages = ocamlTools;
          buildInputs = ocamlLibs;
          OCAMLRUNPARAM = "b"; # backtraces on uncaught exceptions
          # `#use "topfind";;` in the plain `ocaml` toplevel (course notes do this);
          # topfind lives in findlib's site-lib, not in the compiler's stdlib dir.
          OCAMLTOP_INCLUDE_PATH = "${ocp.findlib}/lib/ocaml/${ocp.ocaml.version}/site-lib";
        };

        # Local opam switch (`ml-use --opam`) for repos the shared set can't serve: an
        # older compiler (4.x), pinned versions, libraries not in nixpkgs. opam builds the
        # compiler it picks from the repo's *.opam constraints into ./_opam; Nix only
        # gives opam itself and C libraries/tools (no OCaml, so nothing mixes with the
        # switch). Depexts are off: opam would reach for Homebrew; C libs come from here.
        ocamlOpamShell = pkgs.mkShell {
          packages = with pkgs; [
            opam
            pkg-config
            gnumake
            gnum4
            gnupatch
            rsync # opam copies local sources with rsync; macOS openrsync breaks it
            unzip
            git
            curl
          ];
          buildInputs = with pkgs; [
            # C libraries common opam packages bind (zarith, ctypes, ssl, lwt/libev, ...)
            gmp
            libffi
            zlib
            openssl
            libev
            sqlite
          ];
          OPAMNODEPEXTS = "1";
          OCAMLRUNPARAM = "b";
        };

        # Rust: Nix gives rustup, cargo tools and C libraries; rustup manages the
        # toolchains (~/.rustup). Cloned repos often pin a version or nightly in
        # rust-toolchain.toml (paper code, compilers, Miri, -Z flags), and rustup's
        # proxies (cargo, rustc, rust-analyzer, ... in the rustup package) follow it
        # per directory. rust-analyzer is a rustup component, so it always matches
        # the toolchain in use. `rs-setup` installs the default toolchains.
        # Debugger: rust-lldb uses `lldb` from PATH, i.e. the Command Line Tools'
        # /usr/bin/lldb (signed debugserver; nixpkgs' lldb has none on macOS).
        rustToolchains = {
          stable = [ "rust-analyzer" "rust-src" "clippy" "rustfmt" "llvm-tools" ];
          nightly = [ "rust-src" "miri" "rust-analyzer" ]; # Miri: UB checker for unsafe code
        };
        rs-setup = pkgs.writeShellApplication {
          name = "rs-setup";
          runtimeInputs = [ pkgs.rustup ];
          text = ''
            ${pkgs.lib.concatStrings (pkgs.lib.mapAttrsToList (tc: comps: ''
              echo "rs-setup: ${tc} (${toString comps})"
              rustup toolchain install ${tc} --profile minimal ${pkgs.lib.concatMapStrings (c: "--component ${c} ") comps}
            '') rustToolchains)}
            rustup default stable
            echo "rs-setup: done. Update later: rustup update"
          '';
        };
        rustShell = pkgs.mkShell {
          packages = (with pkgs; [
            rustup
            cargo-expand    # macro expansion
            cargo-show-asm  # cargo asm: asm / LLVM IR / MIR of one function
            cargo-nextest
            bacon           # background cargo check/test/clippy
            hyperfine       # command-line benchmarks
            samply          # sampling profiler (macOS, Firefox profiler UI)
            pkg-config
          ]) ++ [ rs-setup ];
          # C libraries *-sys crates commonly link against
          buildInputs = with pkgs; [ openssl zlib libiconv ];
          RUST_BACKTRACE = "1";
          # Only a file check (no rustup call): direnv stays fast. `cargo install`
          # binaries (~/.cargo/bin) go after the Nix tools on PATH.
          shellHook = ''
            if ! compgen -G "''${RUSTUP_HOME:-$HOME/.rustup}/toolchains/stable-*" > /dev/null; then
              echo "rust: no stable toolchain in ''${RUSTUP_HOME:-$HOME/.rustup} -> run rs-setup" >&2
            fi
            export PATH="$PATH:''${CARGO_HOME:-$HOME/.cargo}/bin"
          '';
        };

        # Scala: like Haskell/cabal, Nix gives only the tools. The Scala version and
        # libraries come from each project's build (build.sbt, project/build.properties,
        # `//> using` directives) and coursier downloads them (~/Library/Caches/Coursier).
        # sbt's launcher runs the sbt version a repo pins, so sbt 1.x repos still work.
        # JDK 21 (LTS): Scala 3 needs 17+. sbt, metals, scala-cli, scala and scalafmt
        # default to `jre` = this same JDK, so everything stays prebuilt in the cache;
        # JAVA_HOME makes forked JVMs (sbt run/test, Bloop, metals' build server) use it.
        scalaJdk = pkgs.jdk21;
        scalaShell = pkgs.mkShell {
          packages = (with pkgs; [
            sbt
            scala-cli   # single files and small exercises: `scala-cli run .`, `scala-cli repl`
            scala_3     # `scala` REPL / runner
            metals      # LSP for nvim (nvim-metals) and Zed
            scalafmt
            coursier    # `cs`: fetch/launch other JVM tools
          ]) ++ [ scalaJdk ];
          JAVA_HOME = scalaJdk.home;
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

        # OCaml for study (PL papers, university courses, OCaml 5 effects/parallelism):
        # `ml-use` writes `.envrc` with `use flake ~/.dotfiles#ocaml`.
        ocaml = ocamlShell;
        # `ml-use --opam`: per-repo opam switch in ./_opam (see ocamlOpamShell).
        ocaml-opam = ocamlOpamShell;

        # Rust for study (systems, concurrency, compilers, paper code, others' repos):
        # `rs-use` writes `.envrc` with `use flake ~/.dotfiles#rust`. Toolchains come
        # from rustup and follow a repo's rust-toolchain.toml (see rustShell).
        rust = rustShell;

        # Scala 3 for study (Functional Programming in Scala): `sc-use` writes `.envrc`
        # with `use flake ~/.dotfiles#scala` (see scalaShell).
        scala = scalaShell;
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
