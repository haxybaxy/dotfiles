# My Dotfiles
<img width="1470" height="956" alt="Screenshot 2026-12-02 at 14 52 52" src="https://github.com/user-attachments/assets/b34cb2ac-c53d-4af9-ae96-92a87af711c9" />

---

- **window manager**: [OmniWM](https://github.com/OmniNull/OmniWM) with the Dwindle layout and AeroSpace-style keybinds
- **top bar**: OmniWM's built-in bar, styled after my old SketchyBar setup, using [sketchybar-app-font](https://github.com/kvndrsslr/sketchybar-app-font) for app icons
- **editor**: [Neovim](https://neovim.io/) 
- **terminal**: [Rex](https://www.superlogical.com/rex/docs/installation)
- **browser**: [Helium](https://helium.computer/) + [Vimium C](https://addons.mozilla.org/en-US/firefox/addon/vimium-c/)
- **colorscheme**: [Nightfox](https://github.com/edeneast/nightfox.nvim)
- **wallpapers**: [Repo](https://github.com/haxybaxy/wallpapers)
- **font**: [BlexMono Nerd Font](https://github.com/ryanoasis/nerd-fonts)

## Setup

1. Install Nix with the [Lix installer](https://lix.systems/install/), and Homebrew.
2. Apply the system config in `nix-darwin/`: Homebrew formulae, casks, App Store apps, VSCodium extensions, and macOS settings.
   ```sh
   sudo -H nix run nix-darwin/nix-darwin-26.11#darwin-rebuild -- switch --flake ~/dotfiles/nix-darwin#aang  # first time
   sudo -H darwin-rebuild switch --flake ~/dotfiles/nix-darwin#aang                                         # after that
   ```
   Nix only sees files git tracks, so `git add` new files in `nix-darwin/` before switching.
3. Link the app configs with `stow <folder>` from this directory, e.g. `stow nvim zsh claude`.










