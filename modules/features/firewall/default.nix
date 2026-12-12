{ ... }:
{
  flake.nixosModules.firewall = import ./_impl/system.nix;
}
