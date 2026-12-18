{ ... }:
{
  flake.nixosModules.services = import ./_impl/system.nix;
}
