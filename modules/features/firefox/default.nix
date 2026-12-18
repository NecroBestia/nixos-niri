{ ... }:
{
  flake.homeManagerModules.firefox = import ./_impl/home.nix;
}
