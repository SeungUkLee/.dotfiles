{ pkgs, ... }:

{
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      KeyRepeat = 2;          # fast key repeat
      InitialKeyRepeat = 15;  # short delay before repeat
      # _HIHideMenuBar = true;  # auto-hide the menu bar
      AppleShowAllExtensions = true;

      # Date & Time → 24-hour time
      AppleICUForce24HourTime = true;

      # Keyboard navigation - on (Full Keyboard Access: all controls)
      # AppleKeyboardUIMode = 2;
  
      # 영어 키를 꾹 누를 때 반복 입력되게 하기 (accent 팝업 대신)
      ApplePressAndHoldEnabled = false;
     
      # Keyboard
      NSAutomaticSpellingCorrectionEnabled = false;
      NSAutomaticCapitalizationEnabled = false;
      NSAutomaticInlinePredictionEnabled = false;
      NSAutomaticPeriodSubstitutionEnabled = false;
      NSAutomaticDashSubstitutionEnabled = false;
      NSAutomaticQuoteSubstitutionEnabled = false;
    };

    dock = {
      autohide = true;
      wvous-br-corner = 14; # Quick Note
      wvous-tr-corner = 10; # Put display to sleep
    };

    trackpad = {
      Clicking = true;  # tap to click
      TrackpadThreeFingerDrag = true;
    };

    # Battery → Show Percentage
    controlcenter.BatteryShowPercentage = true;

    menuExtraClock = {
      # Clock options… → Show date: Never
      ShowDate = 2; # 0 = When space allows, 1 = Always, 2 = Never

      # Show the day of the week - off
      ShowDayOfWeek = false;
    };

    screensaver = {
      # Require password after screen saver begins / display turns off → Immediately
      askForPassword = true;
      askForPasswordDelay = 0;
    };

    finder = {
      # General → New Finder windows show → 홈 디렉토리
      # NewWindowTarget = "PfHm";
      NewWindowTarget = "Home";

      # Advanced → Show all filename extensions
      # AppleShowAllExtensions = true;

      # Advanced → Keep folders on top when sorting by name
      _FXSortFoldersFirst = true;

      # Advanced → When performing a search → Search the Current Folder
      FXDefaultSearchScope = "SCcf";

      # FXPreferredViewStyle = "Nlsv";  # list view by default
      # CreateDesktop = false;          # clean desktop
    };
  };
  
  system.keyboard = {
    enableKeyMapping = true; # Required to configure any key remappings
    remapCapsLockToControl = true;
  };

  # ₩ → ` keybinding is a home-manager option: see ./home-manager.nix
}
