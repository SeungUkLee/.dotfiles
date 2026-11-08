{ ... }:

{
  programs.lsd = {
    enable = true;

    settings = {
      blocks = [ "permission" "user" "size" "date" "name" ];

      date = "relative";

      sorting = {
        "dir-grouping" = "first";
      };
    };
  };
}

