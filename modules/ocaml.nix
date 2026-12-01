{ pkgs, dotfilesDir, ... }:

# OCaml is never global: it comes from a devShell on cd (direnv). See devShells in
# flake.nix.
# - ml-use: any study dir (own exercises, paper implementation, someone else's clone).
#   Writes an untracked `.envrc` using the shared `~/.dotfiles#ocaml` devShell.
# - ml-use --opam [COMPILER]: the repo needs what the shared set can't give (OCaml 4.x,
#   pinned versions, libraries not in nixpkgs). Creates a local opam switch in ./_opam
#   from the repo's *.opam files; `.envrc` uses `~/.dotfiles#ocaml-opam` (opam + C libs).
let
  ml-use = pkgs.writeShellApplication {
    name = "ml-use";
    runtimeInputs = with pkgs; [ coreutils gnugrep findutils git direnv ];
    text = ''
      usage() {
        cat >&2 <<'EOF'
      usage: ml-use [--opam [COMPILER]]
        Uses ${dotfilesDir}#ocaml here (git root, else current dir).
        --opam      local opam switch in ./_opam with this repo's *.opam deps
                    (${dotfilesDir}#ocaml-opam). COMPILER: e.g. 4.14.2 or
                    ocaml-variants.5.2.0+options; default: opam picks one that
                    satisfies the *.opam constraints.
      EOF
        exit 1
      }
      mode=shared
      compiler=""
      case "''${1:-}" in
        "") ;;
        --opam) mode=opam; compiler="''${2:-}"; [ $# -le 2 ] || usage ;;
        *) usage ;;
      esac
      [ "$mode" = opam ] || [ $# -eq 0 ] || usage

      root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
      cd "$root"

      if [ -e flake.nix ]; then
        echo "ml-use: this directory has its own flake.nix; use it instead: echo 'use flake' > .envrc && direnv allow" >&2
        exit 1
      fi
      if [ -e .envrc ]; then
        echo "ml-use: .envrc already exists; not touching it" >&2
        exit 1
      fi

      if [ "$mode" = shared ]; then
        echo "use flake ${dotfilesDir}#ocaml" > .envrc
      else
        # Single quotes on purpose: expands when direnv runs .envrc. Without a switch
        # yet (first run, or after rm -rf _opam) the shell still loads, with opam in it.
        cat > .envrc <<'EOF'
      use flake ${dotfilesDir}#ocaml-opam
      watch_file _opam/.opam-switch/switch-state
      if [ -d _opam ]; then
        eval "$(opam env --switch="$PWD" --set-switch --shell=bash)"
      else
        log_error "no ./_opam switch: opam switch create . --deps-only (or rm .envrc && ml-use --opam)"
      fi
      EOF
      fi

      # Untracked and local-only (also in someone else's repo): .git/info/exclude,
      # not .gitignore. _build/ = dune output, _opam/ = local switch.
      if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        exclude=$(git rev-parse --git-path info/exclude)
        mkdir -p "$(dirname "$exclude")"
        touch "$exclude"
        for pat in /.envrc _build/ /_opam/; do
          grep -qxF "$pat" "$exclude" || echo "$pat" >> "$exclude"
        done
      fi

      direnv allow .

      if [ "$mode" = shared ]; then
        echo "ml-use: $root uses ${dotfilesDir}#ocaml"
        exit 0
      fi

      # Everything below runs inside the ocaml-opam devShell (opam, C libs, OPAMNODEPEXTS).
      run() { direnv exec "$root" "$@"; }

      if [ ! -e "''${OPAMROOT:-$HOME/.opam}/config" ]; then
        echo "ml-use: initializing opam root (''${OPAMROOT:-$HOME/.opam}); no shell setup is written"
        run opam init --bare --no-setup --yes
      fi

      if [ -d _opam ]; then
        echo "ml-use: ./_opam already exists; keeping it"
      else
        opamfiles=$(find . -maxdepth 2 -name '*.opam' -not -path './_opam/*' | head -n 1)
        args=(switch create . --yes)
        if [ -n "$compiler" ]; then
          args+=("$compiler")
        elif [ -z "$opamfiles" ]; then
          echo "ml-use: no *.opam file and no COMPILER given; pass one, e.g. ml-use --opam 4.14.2" >&2
          rm .envrc
          exit 1
        fi
        # With *.opam files, `switch create .` installs their deps only (not the repo).
        [ -z "$opamfiles" ] || args+=(--deps-only)
        echo "ml-use: opam ''${args[*]}  (builds the compiler: a few minutes)"
        run opam "''${args[@]}"
      fi

      # opam's default invariant is loose (e.g. ["ocaml" {>= "4.05.0"}]), so a later
      # `opam install` may "upgrade" the 4.14 a repo needs to 5.x. Pin the compiler
      # the switch was built with.
      version=$(run opam exec --switch="$root" -- ocamlc -version)
      run opam switch set-invariant --switch="$root" --yes "ocaml.$version"
      echo "ml-use: switch invariant: ocaml.$version"

      # Editor/REPL tools matching the switch's compiler, one at a time so one failing
      # doesn't block the other. Best effort: very old compilers may have neither.
      for tool in utop ocaml-lsp-server; do
        if ! run opam install --switch="$root" --yes "$tool"; then
          echo "ml-use: could not install $tool for OCaml $version; continuing without" >&2
        fi
      done

      direnv allow .
      echo "ml-use: $root uses ${dotfilesDir}#ocaml-opam with the local switch ./_opam"
      echo "ml-use: later deps changes: opam install . --deps-only [--with-test]"
    '';
  };
in
{
  home.packages = [ ml-use ];
}
