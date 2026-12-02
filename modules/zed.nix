{ ... }:

{
  programs.zed-editor = {
    enable = true;
    # Language servers come from PATH; Zed loads the project's direnv env, so they
    # come from the project devShell:
    # - haskell: `haskell-language-server-wrapper` (HLS matches the project's GHC)
    # - racket: `racket --lib racket-langserver` (~/.dotfiles#racket + rkt-setup)
    # - ocaml: `ocamllsp` (~/.dotfiles#ocaml, or the repo's ./_opam after ml-use --opam)
    # - rust: built in; `rust-analyzer` is the rustup proxy from ~/.dotfiles#rust, so it
    #   follows the repo's rust-toolchain.toml
    # - scala: `metals` (~/.dotfiles#scala, JAVA_HOME from the same shell)
    extensions = [ "haskell" "racket" "ocaml" "scala" ];
  };
}
