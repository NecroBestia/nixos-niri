{ ... }:
{
  flake.nixosModules.locale = import ./_impl/system.nix;
}
