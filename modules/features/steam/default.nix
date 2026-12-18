{ ... }:
{
  flake.nixosModules.steam = import ./_impl/system.nix;
}
