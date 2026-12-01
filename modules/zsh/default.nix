
{ config, pkgs, lib, dotfilesDir, ... }:

{
  programs.zsh = {
    enable = true;   
    enableCompletion = true;

    # Rebuild the dump only once a day; otherwise skip the security check (-C).
    # Glob into an array so this works without EXTENDED_GLOB.
    completionInit = ''
      autoload -Uz compinit
      _zcompdump_stale=( ''${ZDOTDIR:-$HOME}/.zcompdump(N.mh+24) )
      if (( $#_zcompdump_stale )); then
        compinit
      else
        compinit -C
      fi
      unset _zcompdump_stale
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

      # Pick a PR / issue with fzf and view it
      ghpv = "gh pr list | fzf | awk '{print $1}' | xargs gh pr view";
      ghiv = "gh issue list | fzf | awk '{print $1}' | xargs gh issue view";
    };

    # Custom initalization
    initContent = lib.mkMerge [
      (lib.mkBefore ''
        # If not running interactively, don't do anything
        [[ -o interactive ]] || return

        # There configs should be set before p10k instant prompt
        # Disable Ctrl-S flow control.
        stty stop undef

        # Load direnv env before p10k instant prompt so its log output doesn't trigger the warning;
        # the regular `direnv hook` (added later by home-manager) then has nothing to print.
        if (( ''${+commands[direnv]} )); then
          emulate zsh -c "$(direnv export zsh)"
        fi
  
        if [[ -r "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh" ]]; then
          source "''${XDG_CACHE_HOME:-$HOME/.cache}/p10k-instant-prompt-''${(%):-%n}.zsh"
        fi
      '')
      ''
        [[ ! -f ~/.p10k.zsh ]] || source ~/.p10k.zsh

        # Completion menu & substring matching ("sdf" also matches "asdf")
        zmodload -i zsh/complist
        zstyle ':completion:*' menu select
        zstyle ':completion:*' use-cache on
        zstyle ':completion:*' matcher-list 'r:|[._-]=* r:|=*' 'l:|=* r:|=*'

        # Match the previous .zshrc behavior.
        WORDCHARS='''
  
        # Do not highlight pasted text.
        zle_highlight+=('paste:none')
      ''
    ];
  };
  
  # programs.zsh.zprof.enable = true;

  # Out-of-store symlink so `p10k configure` can write back to the repo
  home.file.".p10k.zsh".source =
    config.lib.file.mkOutOfStoreSymlink "${dotfilesDir}/modules/zsh/p10k.zsh";
}
