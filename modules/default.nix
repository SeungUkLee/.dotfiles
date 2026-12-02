{ pkgs, user, homeDir, ... }:

{
  imports = [
    ./nvim
    ./zsh

    ./claude-code.nix
    ./direnv.nix
    ./fzf.nix
    ./ghostty.nix
    ./git.nix
    ./haskell.nix
    ./herdr.nix
    ./lsd.nix
    ./ocaml.nix
    ./racket.nix
    ./rust.nix
    ./scala.nix
    ./tmux.nix
    ./zed.nix
  ];

  home.username = user;
  home.homeDirectory = homeDir;
  home.stateVersion = "26.05";

  home.packages = with pkgs; [
    fd
    bat
    gh
    jq
    yq
    ripgrep 
  ];

  home.sessionVariables = {
    LANG = "en_US.UTF-8";
    LC_CTYPE = "en_US.UTF-8";
  };
}
