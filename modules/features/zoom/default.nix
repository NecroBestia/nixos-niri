{ ... }:
{
  flake.nixosModules.zoom = import ./_impl/system.nix;
  flake.homeManagerModules.zoom = import ./_impl/home.nix;
}
