{ ... }:

{
  programs.git = {
    enable = true;

    signing = {
      format = "ssh";
      key = "~/.ssh/id_ed25519.pub";
      signByDefault = true; # commit.gpgsign = true (+ tag.gpgsign)
      # gpg.ssh.allowedSignersFile → `git log --show-signature` 로컬 검증용
      allowedSigners = ''
        inheritlucem@gmail.com namespaces="git" ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIC88SeFOIz+UOH3bOEYzvkU8D4mlVjreSdAKS8As+56I
      '';
    };

    # ~/.config/git/ignore (기존 ~/.gitignore_global)
    ignores = [
      ".DS_Store"
      ".direnv"
    ];

    settings = {
      user = {
        name = "SeungukLee";
        email = "inheritlucem@gmail.com";
      };
      core = {
        precomposeunicode = true;
        quotepath = false;
      };
      diff.algorithm = "histogram";
      init.defaultBranch = "main";
      pull.rebase = true;
      rebase = {
        autosquash = true;
        autostash = true;
      };
      merge = {
        tool = "nvimdiff";
        conflictstyle = "zdiff3";
      };
      log.date = "iso";
      branch.sort = "-committerdate";
      tag.sort = "-taggerdate";
      rerere.enabled = true;
    };
  };

  programs.delta = {
    enable = true;
    enableGitIntegration = true; # core.pager, interactive.diffFilter 자동 설정
    options = {
      side-by-side = true;
      line-numbers-left-format = "";
      line-numbers-right-format = "│ ";
      navigate = true;
    };
  };
}

