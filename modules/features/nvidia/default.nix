{ ... }:
{
  flake.nixosModules.nvidia = import ./_impl/system.nix;
}
