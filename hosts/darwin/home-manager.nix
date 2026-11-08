{ homeManagerPath, user, homeDir, ... }:

{
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.extraSpecialArgs = { inherit user homeDir; };
  home-manager.users.${user}= import homeManagerPath;
}
