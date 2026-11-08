{ config, pkgs, ... }:

let
  dotfiles = "${config.home.homeDirectory}/.dotfiles";
in

{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    # viAlias = true;
    vimAlias = true;
    sideloadInitLua = true;
  };

  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfiles}/modules/nvim/config";
}
