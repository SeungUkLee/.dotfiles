{ pkgs, ... }:

{
  programs.tmux = {
    enable = true;
  
    prefix = "C-a";
    baseIndex = 1;
    keyMode = "vi";
    escapeTime = 0;
  
    terminal = "xterm-256color";
  
    plugins = [
      pkgs.tmuxPlugins.sensible
      pkgs.tmuxPlugins.prefix-highlight
      pkgs.tmuxPlugins.pain-control
    ];
  
    extraConfig = ''
      # Fix Home/End key
      bind-key -n Home send Escape "OH"
      bind-key -n End send Escape "OF"
  
      # Theme
      set -ga terminal-overrides ',*256col*:Tc'
      set -g status-bg colour235
      set -g status-fg colour245
      set -g status-position top
      set -g window-status-format ' #I:#W '
      set -g window-status-current-format '#[fg=colour7] #I:#W#{?window_zoomed_flag, #[fg=yellow]Z#[fg=colour7],} #[default]'
      set -g status-right '#{prefix_highlight} %Y-%m-%d %H:%M #[default]'
    '';
  };
}

