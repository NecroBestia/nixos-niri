{ ... }:
{
  flake.homeManagerModules.btop =
    { ... }: { imports = [ ./_impl/home.nix ]; };
}
