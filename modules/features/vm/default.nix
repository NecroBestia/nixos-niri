{ ... }:
{
  flake.nixosModules.vm = import ./_impl/system.nix;
}
