{ pkgs, user, platform, homeDir, ... }:

{
  imports = [
    ./home-manager.nix
    ./homebrew.nix
    ./preferences.nix
    ./shell.nix
  ];

  # Determinate already manages the Nix daemon, so nix-darwin shouldn't.
  nix.enable = false;

  nixpkgs.config.allowUnfree = true;
  nixpkgs.hostPlatform = platform;

  users.users.${user}.home = homeDir;

  fonts.packages = [ pkgs.jetbrains-mono ];

  system.primaryUser = user;
  system.stateVersion = 6;

  networking.hostName      = user;
  networking.localHostName = user;
  networking.computerName  = user;

  security.pam.services.sudo_local.touchIdAuth = true;
}

