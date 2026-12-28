{ ... }:
{
  flake.nixosModules.mimeapps = import ./_impl/system.nix;
  flake.homeManagerModules.mimeapps = import ./_impl/home.nix;
}
