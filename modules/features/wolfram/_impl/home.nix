{ pkgs, ... }:
{
  home.packages = [ (import ./wolfram-engine.nix { inherit pkgs; }) ];
}
