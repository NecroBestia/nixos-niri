{ ... }:
{
  flake.nixosModules.audio = import ./_impl/system.nix;
}
