{ ... }:
{
  flake.nixosModules.niri = import ./_impl/system.nix;
  flake.homeManagerModules.niri = import ./_impl/home.nix;
}
