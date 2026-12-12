{ ... }:
{
  flake.homeManagerModules.noctalia =
    { imports = [ ./_impl/module.nix ./_impl/plugins.nix ]; };
}
