{ pkgs, user, ... }:

{
  nix-homebrew = {
    enable = true;
    inherit user;
  };

  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";  # remove anything not listed here
    onActivation.autoUpdate = true;
    onActivation.extraFlags = [ "--force" ];
    brews = [];
    casks = [ 
      "obsidian" "zotero" "logseq" "google-drive"
      "google-chrome"
      "discord" "notion"
      "rectangle" "stats"
      "claude"
    ];
  };
}

