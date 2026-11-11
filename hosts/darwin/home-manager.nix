{ homeManagerPath, user, homeDir, dotfilesDir, ... }:

{
  home-manager.useGlobalPkgs = true;
  home-manager.useUserPackages = true;
  home-manager.extraSpecialArgs = { inherit user homeDir dotfilesDir; };

  home-manager.users.${user} = {
    imports = [ homeManagerPath ];

    # macOS-only home-manager settings
    # 한글 입력 중 ₩ 대신 ` 입력 (Opt+₩ → ₩)
    # ~/Library/KeyBindings/DefaultKeyBinding.dict (home-manager가 복사로 설치)
    targets.darwin.keybindings = {
      "₩"  = [ "insertText:" "`" ];
      "~₩" = [ "insertText:" "₩" ];
    };
  };
}
