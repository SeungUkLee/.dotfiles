
{ config, pkgs, lib, ... }:

{
  programs.zsh = {
    enable = true;   
    enableCompletion = true;

    completionInit = ''
      autoload -Uz compinit
      if [[ -n ''${ZDOTDIR:-$HOME}/.zcompdump(#qN.mh+24) ]]; then
        compinit
      else
        compinit -C
      fi
    '';

    autocd = true;
    defaultKeymap = "emacs";
    
    # Plugins
    autosuggestion.enable = true;
    fastSyntaxHighlighting.enable = true;
    historySubstringSearch = {
      enable = true;
      searchUpKey = "^P";
      searchDownKey = "^N";
    };
    
    plugins = [
      {
        name = "powerlevel10k";
        src = pkgs.zsh-powerlevel10k;
        file = "share/zsh-powerlevel10k/powerlevel10k.zsh-theme";
      }
    ];

    # History
    history = {
      size = 90000;
      save = 90000;
      path = "${config.home.homeDirectory}/.zsh_history";
      ignoreAllDups = true;
      share = true;
    };

    # Shell Options
    setOptions = [ "COMPLETE_IN_WORD" "ALWAYS_TO_END"];

    # Aliases
    shellAliases = {
      bat = "bat --theme=$(defaults read -globalDomain AppleInterfaceStyle &> /dev/null && echo default || echo GitHub)";

      l = "lsd";
      # ls = "lsd";
      # ll = "lsd -l";
      # lla = "lsd -Al";
      ltt = "lsd --tree --depth=2";

      mv = "mv -i";
      cp = "cp -i";
      rm = "rm -i";

      ".." = "cd ..";
      "..." = "cd ../..";

      fdm = "fd --hidden --no-ignore";
    };

    # Custom initalization
    # initContent = ''
    #   # Disable Ctrl-S flow control.
    #   stty stop undef

    #   # GPG needs to know which terminal is currently active.
    #   export GPG_TTY="$(tty)"

    #   # Match the previous .zshrc behavior.
    #   WORDCHARS='''

    #   # Do not highlight pasted text.
    #   zle_highlight+=('paste:none')
    # '';

    initContent = lib.mkMerge [
      (lib.mkBefore ''
        # If not running interactively, don't do anything
        [[ -o interactive ]] || return

        # There configs should be set before p10k instant prompt
        # Disable Ctrl-S flow control.
        stty stop undef
  
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''
        [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

        # GPG needs to know which terminal is currently active.
        export GPG_TTY="$(tty)"
  
        # Match the previous .zshrc behavior.
        WORDCHARS='''
  
        # Do not highlight pasted text.
        zle_highlight+=('paste:none')
      ''
    ];
  };
  
  # programs.zsh.zprof.enable = true;

  home.file.".p10k.zsh".source = ./p10k.zsh;
}
