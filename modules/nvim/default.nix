{ config, pkgs, dotfilesDir, ... }:

{
  programs.neovim = {
    enable = true;
    defaultEditor = true;
    # viAlias = true;
    vimAlias = true;
    vimdiffAlias = true;
    sideloadInitLua = true;

    # Only on nvim's PATH, not global
    extraPackages = with pkgs; [
      lazygit
      tree-sitter
    ];
  };

  home.file.".config/nvim".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/modules/nvim/config";
}
