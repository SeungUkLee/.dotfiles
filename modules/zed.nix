{ ... }:

{
  programs.zed-editor = {
    enable = true;
    # The Haskell extension runs `haskell-language-server-wrapper` from PATH.
    # Zed loads the project's direnv env, so HLS comes from the project devShell.
    extensions = [ "haskell" ];
  };
}
