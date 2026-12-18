{ ... }:
{
  flake.nixosModules.displayManager = import ./_impl/system.nix;
}
