{ ... }:
{
  flake.nixosModules.containers = import ./_impl/system.nix;
}
