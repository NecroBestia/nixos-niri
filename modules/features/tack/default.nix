{ ... }:
{
  flake.nixosModules.tack =
    { inputs, pkgs, ... }:
    {
      nix.settings = {
        extra-substituters = [ "https://cache.manic.systems" ];
        extra-trusted-public-keys = [
          "cache.manic.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s="
        ];
      };
      programs.tack.enable = true;
      programs.tack.package =
        inputs.unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.tack;
    };
}
