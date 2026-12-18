{
  description = "nix-darwin config for aang";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.11";
    nix-darwin.url = "github:nix-darwin/nix-darwin/nix-darwin-26.11";
    nix-darwin.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    { self, nix-darwin, ... }:
    {
      # Apply with: sudo darwin-rebuild switch --flake ~/dotfiles/nix-darwin
      darwinConfigurations.aang = nix-darwin.lib.darwinSystem {
        specialArgs = { inherit self; };
        modules = [
          ./configuration.nix
          ./homebrew.nix
          ./defaults.nix
        ];
      };
    };
}
