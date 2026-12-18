{ self, lib, ... }:
{
  system.primaryUser = "zaidalsaheb";

  nix.settings.experimental-features = "nix-command flakes";

  # macOS's /etc/zprofile ran path_helper, which added /etc/paths and /etc/paths.d; nix-darwin's
  # doesn't. Append the folders from those files that exist here, after the standard ones.
  # (Homebrew itself comes from `brew shellenv` in ~/.zprofile.)
  environment.systemPath = lib.mkAfter [
    "/System/Cryptexes/App/usr/bin"
    "/Library/Apple/usr/bin"
    "/opt/podman/bin"
    "/Library/TeX/texbin"
  ];

  # nix-darwin writes /etc/zshrc. The user's ~/.zshrc already runs compinit and starship,
  # so skip the system-wide completion and prompt setup to keep shell startup fast.
  programs.zsh = {
    enable = true;
    enableCompletion = false;
    enableBashCompletion = false;
    promptInit = "";
  };

  # Set Git commit hash for darwin-version.
  system.configurationRevision = self.rev or self.dirtyRev or null;

  # Used for backwards compatibility, please read the changelog before changing.
  # $ darwin-rebuild changelog
  system.stateVersion = 6;

  nixpkgs.hostPlatform = "aarch64-darwin";
}
