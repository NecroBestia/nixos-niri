{ ... }:
{
  flake.nixosModules.bluetooth = import ./_impl/system.nix;
}
