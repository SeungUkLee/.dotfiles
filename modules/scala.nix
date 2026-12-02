{ pkgs, dotfilesDir, ... }:

# Scala and the JDK are never global: they come from the shared `~/.dotfiles#scala`
# devShell (see devShells in flake.nix) on cd (direnv).
# - sc-use: any study dir (FPIS exercises, someone else's sbt/scala-cli repo).
#   Writes an untracked `.envrc` using that devShell; nothing tracked is touched.
#   The Scala version and libraries come from the repo's build (sbt/scala-cli).
let
  sc-use = pkgs.writeShellApplication {
    name = "sc-use";
    runtimeInputs = with pkgs; [ coreutils gnugrep git direnv ];
    text = ''
      usage() {
        cat >&2 <<'EOF'
      usage: sc-use
        Uses ${dotfilesDir}#scala here (git root, else current dir).
      EOF
        exit 1
      }
      [ $# -eq 0 ] || usage

      root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
      cd "$root"

      if [ -e flake.nix ]; then
        echo "sc-use: this directory has its own flake.nix; use it instead: echo 'use flake' > .envrc && direnv allow" >&2
        exit 1
      fi
      if [ -e .envrc ]; then
        echo "sc-use: .envrc already exists; not touching it" >&2
        exit 1
      fi

      echo "use flake ${dotfilesDir}#scala" > .envrc

      # Untracked and local-only (also in someone else's repo): .git/info/exclude,
      # not .gitignore. target/ = sbt output (also project/target/), the rest are
      # metals/bloop/BSP/scala-cli working dirs.
      if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        exclude=$(git rev-parse --git-path info/exclude)
        mkdir -p "$(dirname "$exclude")"
        touch "$exclude"
        for pat in /.envrc target/ .bsp/ .metals/ .bloop/ .scala-build/ project/metals.sbt; do
          grep -qxF "$pat" "$exclude" || echo "$pat" >> "$exclude"
        done
      fi

      direnv allow .
      echo "sc-use: $root uses ${dotfilesDir}#scala"
      if [ -e project/build.properties ]; then
        echo "sc-use: sbt project: $(grep -h 'sbt.version' project/build.properties) (the sbt launcher fetches it)"
      fi
    '';
  };
in
{
  home.packages = [ sc-use ];
}
