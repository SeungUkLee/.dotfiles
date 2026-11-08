{ pkgs, lib, ... }:

{
  programs.ghostty = {
    enable = true;
    package = pkgs.ghostty-bin;
    settings = {
      font-family = [ "JetBrains Mono" "Apple SD Gothic Neo" ];
      font-size = 14;
      cursor-style = "block";

      theme = "gruvbox-dark-medium";

      window-padding-x = 4;
      window-padding-y = 4;
      # window-padding-color = "extend";
      # window-padding-balance = true;

      macos-icon = "chalkboard";
      macos-option-as-alt = true;

      split-divider-color = "#444444";
      resize-overlay = "never";

      bell-features = "no-system,no-audio,attention,title,border";
      quit-after-last-window-closed = true;
    };

    themes.gruvbox-dark-medium = {
      background = "#282828";
      foreground = "#ebdbb2";

      selection-background = "#504945";
      selection-foreground = "#ebdbb2";

      cursor-color = "#ebdbb2";
      cursor-text = "#282828";

      palette = [
        "0=#282828"
        "1=#fb4934"
        "2=#b8bb26"
        "3=#fabd2f"
        "4=#83a598"
        "5=#d3869b"
        "6=#8ec07c"
        "7=#ebdbb2"

        "8=#665c54"
        "9=#fb4934"
        "10=#b8bb26"
        "11=#fabd2f"
        "12=#83a598"
        "13=#d3869b"
        "14=#8ec07c"
        "15=#fbf1c7"
      ];
    };
  };
}

