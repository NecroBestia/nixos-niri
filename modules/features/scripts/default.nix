{ ... }:
{
  flake.homeManagerModules.scripts =
    { pkgs, ... }:
    let scripts = import ./_impl/scripts.nix { inherit pkgs; };
    in {
      home.packages = [ scripts.spotify-startup scripts.niri-symlinks ];
    };
}
