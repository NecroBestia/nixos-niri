{
  description = "nixFlake-tack — tack + flake-parts (híbrido)";

  inputs = { };

  outputs = { self }:
    let
      pins = (import ./.tack) { };
      inputs = pins // { inherit self; };
    in
    pins.flake-parts.lib.mkFlake { inherit inputs self; } {
      systems = [ "x86_64-linux" ];
      imports = [
        ({ lib, ... }: {
          options.flake.homeManagerModules = lib.mkOption {
            type = lib.types.lazyAttrsOf lib.types.raw;
            default = { };
          };
        })
        (pins.import-tree ./modules/features)
        ./modules/hosts/desktop.nix
        ./modules/hosts/notebook.nix
        ./modules/hosts/home.nix
      ];
    };
}
