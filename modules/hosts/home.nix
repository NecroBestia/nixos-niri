{ self, inputs, ... }:
let
  system = "x86_64-linux";
  mkHome = hostname: inputs.home-manager.lib.homeManagerConfiguration {
    pkgs = import inputs.nixpkgs {
      inherit system;
      config.allowUnfree = true;
    };
    extraSpecialArgs = {
      inherit inputs hostname;
      pkgs-unstable = import inputs.unstable {
        inherit system;
        config.allowUnfree = true;
      };
    };
    modules = [
      self.homeManagerModules.base-home
      self.homeManagerModules.mimeapps
      self.homeManagerModules.niri
      self.homeManagerModules.noctalia
      self.homeManagerModules.kitty
      self.homeManagerModules.zathura
      self.homeManagerModules.sioyek
      self.homeManagerModules.nvim
      self.homeManagerModules.opencode
      self.homeManagerModules.dsh
      self.homeManagerModules.firefox
      self.homeManagerModules.scripts
      self.homeManagerModules.btop
      self.homeManagerModules.spotifyd
      self.homeManagerModules.zoom
      self.homeManagerModules.vlc
      self.homeManagerModules.nomacs
      self.homeManagerModules.mupdf
      self.homeManagerModules.spotatui
      self.homeManagerModules.kdenlive
      self.homeManagerModules.obsidian
      self.homeManagerModules.vscodium
      self.homeManagerModules.codex
      self.homeManagerModules.xournalpp
      self.homeManagerModules.krita
      self.homeManagerModules.osu-lazer
      self.homeManagerModules.librewolf
      self.homeManagerModules.wolfram
      self.homeManagerModules.antigravity
      ../../home-manager/hosts/${hostname}/default.nix
    ];
  };
in
{
  flake.homeConfigurations."necro@desktop" = mkHome "desktop";
  flake.homeConfigurations."necro@notebook" = mkHome "notebook";
}
