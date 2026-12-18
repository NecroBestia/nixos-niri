{ ... }:
{
  flake.nixosModules.bootloader = import ./_impl/system.nix;
}
