# macOS settings, captured from this Mac's `defaults read` values on 2026-12-18.
# They are applied on every `darwin-rebuild switch`; a change made in System Settings
# lasts until the next switch. Removing a line here does not reset the setting.
{ ... }:
{
  system.defaults = {
    NSGlobalDomain = {
      AppleInterfaceStyle = "Dark";
      AppleShowAllExtensions = true;
      ApplePressAndHoldEnabled = false;
      NSAutomaticCapitalizationEnabled = true;
      NSAutomaticPeriodSubstitutionEnabled = true;
      NSWindowShouldDragOnGesture = true;
      _HIHideMenuBar = true; # OmniWM draws its own bar
    };

    dock = {
      autohide = true;
      autohide-delay = 0.0;
      autohide-time-modifier = 0.0;
      orientation = "bottom";
      tilesize = 72;
      minimize-to-application = true;
      show-recents = false;
      wvous-br-corner = 4; # bottom-right hot corner: Desktop
      persistent-apps = [
        "/Applications/Helium.app"
        "/Applications/Rex.app"
        "/Applications/OrbStack.app"
        "/Applications/ChatGPT.app"
        "/Applications/WhatsApp.app"
        "/Applications/Grok Bot.app"
        "/Applications/Obsidian.app"
      ];
    };

    finder = {
      AppleShowAllFiles = true;
      ShowPathbar = true;
      ShowStatusBar = true;
      FXPreferredViewStyle = "Nlsv"; # list view
      FXDefaultSearchScope = "SCcf"; # search the current folder
      _FXShowPosixPathInTitle = true;
      FXRemoveOldTrashItems = true;
      ShowExternalHardDrivesOnDesktop = true;
      ShowHardDrivesOnDesktop = false;
      ShowRemovableMediaOnDesktop = true;
      ShowMountedServersOnDesktop = false;
    };

    trackpad = {
      Clicking = false;
      TrackpadRightClick = true;
      TrackpadThreeFingerDrag = false;
      Dragging = false;
      FirstClickThreshold = 1;
      SecondClickThreshold = 1;
      TrackpadThreeFingerTapGesture = 0;
    };

    WindowManager = {
      GloballyEnabled = false; # Stage Manager off
      HideDesktop = true;
      EnableTiledWindowMargins = false;
      AppWindowGroupingBehavior = true;
      StandardHideWidgets = false;
      StageManagerHideWidgets = false;
    };

    menuExtraClock = {
      ShowDate = 2;
      ShowDayOfWeek = false;
      ShowAMPM = true;
    };

    hitoolbox.AppleFnUsageType = "Change Input Source";

    # Settings without a typed nix-darwin option.
    CustomUserPreferences = {
      NSGlobalDomain = {
        AppleReduceDesktopTinting = true;
        AppleAccentColor = 5;
        AppleHighlightColor = "0.698039 0.843137 1.000000 Blue";
      };
      "com.apple.finder" = {
        NewWindowTarget = "PfAF"; # new windows open Recents
      };
    };
  };
}
