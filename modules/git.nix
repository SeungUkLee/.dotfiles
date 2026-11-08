{ ... }:

{
  programs.git = {
    enable = true;

    signing = {
      format = "ssh";
      key = "~/.ssh/id_ed25519.pub";
      signByDefault = true; # commit.gpgsign = true (+ tag.gpgsign)
    };

    # 기존 ~/.gitignore_global 내용을 여기로 옮기기
    # ignores = [
    #   ".DS_Store"
    #   # ...
    # ];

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

