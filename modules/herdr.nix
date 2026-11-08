{ ... }:

{
  programs.herdr = {
    enable = true;

    settings = {
      onboarding = false;

      ui = {
        tab_bar_right = [
          { type = "datetime"; format = "%Y-%m-%d %H:%M"; }
        ];
      };
      keys = {
        prefix = "ctrl+a";
        split_vertical   = "prefix+|";
        rename_tab = "prefix+,";
        command = [
          {
            key = "prefix+x";
            type = "popup";
            description = "close pane (confirm)";
            width = 36;
            height = 5;
            command = ''
              printf 'Close this pane? [y/N] '
              read -r ans
              case "$ans" in
                y|Y) "$HERDR_BIN_PATH" pane close "$HERDR_ACTIVE_PANE_ID" ;;
              esac
            '';
          }
        ];
      };
    };
  };
}
