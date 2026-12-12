{ ... }:
{
  flake.nixosModules.fileManager = import ./_impl/system.nix;
}
