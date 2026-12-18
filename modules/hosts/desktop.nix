{ self, inputs, ... }:
let
  system = "x86_64-linux";
in
{
  flake.nixosConfigurations.desktop = inputs.nixpkgs.lib.nixosSystem {
    inherit system;
    specialArgs = {
      inherit inputs;
      pkgs-unstable = import inputs.unstable {
        inherit system;
        config.allowUnfree = true;
      };
      hostname = "desktop";
    };
    modules = [
      ../../nixos/hosts/desktop/configuration.nix
      self.nixosModules.base
      self.nixosModules.tack
      self.nixosModules.niri
      self.nixosModules.audio
      self.nixosModules.bluetooth
      self.nixosModules.locale
      self.nixosModules.services
      self.nixosModules.firewall
      self.nixosModules.containers
      self.nixosModules.vm
      self.nixosModules.bootloader
      self.nixosModules.displayManager
      self.nixosModules.fileManager
      self.nixosModules.mimeapps
      self.nixosModules.nvidia
      self.nixosModules.steam
      self.nixosModules.zoom
      self.nixosModules.freecad
    ];
  };
}
