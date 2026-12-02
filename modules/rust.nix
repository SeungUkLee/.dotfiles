{ pkgs, dotfilesDir, ... }:

# Rust is never global: rustup and the cargo tools come from the shared
# `~/.dotfiles#rust` devShell (see devShells in flake.nix) on cd (direnv).
# - rs-use: any study dir (own exercises, paper implementation, someone else's clone).
#   Writes an untracked `.envrc` using that devShell; nothing tracked is touched.
# - Inside the devShell: rs-setup (stable + nightly toolchains into ~/.rustup, once).
#   A repo's rust-toolchain.toml picks its own toolchain; rustup installs it on use.
let
  rs-use = pkgs.writeShellApplication {
    name = "rs-use";
    runtimeInputs = with pkgs; [ coreutils gnugrep gnused git direnv ];
    text = ''
      usage() {
        cat >&2 <<'EOF'
      usage: rs-use
        Uses ${dotfilesDir}#rust here (git root, else current dir).
      EOF
        exit 1
      }
      [ $# -eq 0 ] || usage

      root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
      cd "$root"

      if [ -e flake.nix ]; then
        echo "rs-use: this directory has its own flake.nix; use it instead: echo 'use flake' > .envrc && direnv allow" >&2
        exit 1
      fi
      if [ -e .envrc ]; then
        echo "rs-use: .envrc already exists; not touching it" >&2
        exit 1
      fi

      echo "use flake ${dotfilesDir}#rust" > .envrc

      # Untracked and local-only (also in someone else's repo): .git/info/exclude,
      # not .gitignore. target/ = cargo build output.
      if git rev-parse --is-inside-work-tree > /dev/null 2>&1; then
        exclude=$(git rev-parse --git-path info/exclude)
        mkdir -p "$(dirname "$exclude")"
        touch "$exclude"
        for pat in /.envrc target/; do
          grep -qxF "$pat" "$exclude" || echo "$pat" >> "$exclude"
        done
      fi

      direnv allow .
      echo "rs-use: $root uses ${dotfilesDir}#rust"
      for f in rust-toolchain.toml rust-toolchain; do
        if [ -e "$f" ]; then
          echo "rs-use: $f pins a toolchain; rustup installs it on the first cargo run:"
          sed 's/^/  /' "$f"
        fi
      done
      echo "rs-use: if direnv prints 'run rs-setup', run it"
    '';
  };
in
{
  home.packages = [ rs-use ];
}
