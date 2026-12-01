{ pkgs, dotfilesDir, ... }:

# Racket is never global: it comes from the shared `~/.dotfiles#racket` devShell
# (see devShells in flake.nix) on cd (direnv).
# - rkt-use: any study dir (own repo, paper implementation, someone else's clone).
#   Writes an untracked `.envrc` using that devShell; nothing tracked is touched.
# - Inside the devShell: rkt-setup (declared tools), rkt-deps (this repo's info.rkt deps).
let
  rkt-use = pkgs.writeShellApplication {
    name = "rkt-use";
    runtimeInputs = with pkgs; [ coreutils gnugrep git direnv ];
    text = ''
      usage() {
        cat >&2 <<'EOF'
      usage: rkt-use [--isolated]
        Uses ${dotfilesDir}#racket here (git root, else current dir).
        --isolated  raco packages go to ./.racket instead of the shared user scope
                    (only when this repo's deps conflict with other repos')
      EOF
        exit 1
      }
      isolated=0
      case "''${1:-}" in
        "") ;;
        --isolated) isolated=1 ;;
        *) usage ;;
      esac
      [ $# -le 1 ] || usage

      root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
      cd "$root"

      if [ -e flake.nix ]; then
        echo "rkt-use: this directory has its own flake.nix; use it instead: echo 'use flake' > .envrc && direnv allow" >&2
        exit 1
      fi
      if [ -e .envrc ]; then
        echo "rkt-use: .envrc already exists; not touching it" >&2
        exit 1
      fi

      {
        if [ "$isolated" = 1 ]; then
          # Before `use flake`, so the devShell's shellHook checks this addon-dir.
          # Single quotes on purpose: $PWD expands when direnv runs .envrc.
          # shellcheck disable=SC2016
          echo 'export PLTADDONDIR="$PWD/.racket"'
        fi
        echo "use flake ${dotfilesDir}#racket"
      } > .envrc

      # Untracked and local-only (also in someone else's repo): .git/info/exclude,
      # not .gitignore. compiled/ = raco make / DrRacket output next to sources.
      if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        exclude=$(git rev-parse --git-path info/exclude)
        mkdir -p "$(dirname "$exclude")"
        touch "$exclude"
        for pat in /.envrc compiled/ /.racket/; do
          grep -qxF "$pat" "$exclude" || echo "$pat" >> "$exclude"
        done
      fi

      direnv allow .
      if [ "$isolated" = 1 ]; then
        echo "rkt-use: $root uses ${dotfilesDir}#racket, packages isolated in ./.racket"
      else
        echo "rkt-use: $root uses ${dotfilesDir}#racket (shared user scope)"
      fi
      echo "rkt-use: if direnv prints 'run rkt-setup', run it; if the repo has info.rkt deps, run rkt-deps"
    '';
  };
in
{
  home.packages = [ rkt-use ];
}
