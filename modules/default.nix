{ pkgs, user, homeDir, ... }:

{
  imports = [
    ./nvim
    ./zsh

    ./claude-code.nix
    ./fzf.nix
    ./ghostty.nix
    ./git.nix
    ./herdr.nix
    ./lsd.nix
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
    FZF_COMPLETION_TRIGGER = "**";
  };
}
