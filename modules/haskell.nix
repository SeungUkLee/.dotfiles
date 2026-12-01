{ pkgs, dotfilesDir, ... }:

# Haskell toolchains are never global: they come from a devShell on cd (direnv).
# - hs-init: new own project. `nix flake init -t ~/.dotfiles#haskell` plus renaming
#   the package (app.cabal, `name:`, executable) to the current directory's name.
# - hs-use: someone else's project. Untracked `.envrc` using the shared
#   `~/.dotfiles#haskell` devShell (see devShells in flake.nix).
let
  hs-init = pkgs.writeShellApplication {
    name = "hs-init";
    runtimeInputs = with pkgs; [ gnused coreutils git ];
    text = ''
      usage() { echo "usage: hs-init [package-name]   (default: current directory name)" >&2; exit 1; }
      [ $# -le 1 ] || usage
      case "''${1:-}" in -h|--help) usage ;; esac

      # Cabal package names: lowercase alnum components joined by '-',
      # each component must contain a letter.
      raw="''${1:-$(basename "$PWD")}"
      name=$(printf '%s' "$raw" | tr '[:upper:]' '[:lower:]' | sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//')
      if [ -z "$name" ] || ! printf '%s' "$name" | grep -Eq '^([a-z0-9]*[a-z][a-z0-9]*)(-[a-z0-9]*[a-z][a-z0-9]*)*$'; then
        echo "hs-init: '$raw' -> '$name' is not a valid cabal package name; pass one: hs-init <name>" >&2
        exit 1
      fi

      existing=( ./*.cabal flake.nix )
      if [ -e "''${existing[0]}" ] || [ -e flake.nix ]; then
        echo "hs-init: a .cabal file or flake.nix already exists here" >&2
        exit 1
      fi

      nix flake init -t "${dotfilesDir}#haskell"

      mv app.cabal "$name.cabal"
      sed -i -E "s/^(name:[[:space:]]+).*/\1$name/; s/^executable app$/executable $name/" "$name.cabal"

      # nix flake init stages files in a git repo; flakes only see tracked files.
      if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        git add -A -- app.cabal "$name.cabal"
      fi

      echo "hs-init: created package '$name'. Next: direnv allow && cabal run $name"
    '';
  };

  # For other people's projects: use the shared devShell (flake.nix `devShells.haskell`)
  # without adding any tracked file. `.envrc` and `dist-newstyle/` go into
  # .git/info/exclude, so nothing shows up in `git status` or a PR.
  hs-use = pkgs.writeShellApplication {
    name = "hs-use";
    runtimeInputs = with pkgs; [ coreutils gnugrep git direnv ];
    text = ''
      usage() { echo "usage: hs-use [shell]   (default: haskell; others: see devShells in ${dotfilesDir}/flake.nix)" >&2; exit 1; }
      [ $# -le 1 ] || usage
      case "''${1:-}" in -h|--help) usage ;; esac
      shell="''${1:-haskell}"

      root=$(git rev-parse --show-toplevel 2>/dev/null) || { echo "hs-use: not inside a git repository" >&2; exit 1; }
      cd "$root"

      if [ -e flake.nix ]; then
        echo "hs-use: this project has its own flake.nix; use it instead: echo 'use flake' > .envrc && direnv allow" >&2
        exit 1
      fi
      if [ -e .envrc ]; then
        echo "hs-use: .envrc already exists; not touching it" >&2
        exit 1
      fi

      echo "use flake ${dotfilesDir}#$shell" > .envrc

      exclude=$(git rev-parse --git-path info/exclude)
      mkdir -p "$(dirname "$exclude")"
      touch "$exclude"
      for pat in /.envrc /dist-newstyle/; do
        grep -qxF "$pat" "$exclude" || echo "$pat" >> "$exclude"
      done

      direnv allow .
      echo "hs-use: $root now uses ${dotfilesDir}#$shell (.envrc, dist-newstyle/ excluded from git)"

      if [ -e stack.yaml ]; then
        echo "hs-use: note: stack project. cabal picks deps from Hackage, not the stack resolver;" >&2
        echo "        check that the resolver's GHC (stack.yaml) is close to this shell's GHC." >&2
      fi
    '';
  };
in
{
  home.packages = [ hs-init hs-use ];
}
