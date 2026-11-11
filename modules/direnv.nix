{ ... }:

{
  # Project-level environments: `.envrc` with `use flake` loads a devShell on cd.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
  };
}
