#===================================================================
# DEEPSEEK HARNESS (dsh) — paquete de nixpkgs-unstable
#===================================================================
# Reemplaza el wrapper casero que vivía acá (npx + ~/.npm/_npx +
# ~/.dsh/profiles + parche "Always allow"). Retirado el 2026-11-25:
#
#   - nixpkgs-unstable empaqueta dsh (0.2.2-rc.3, MIT) y está en la
#     caché binaria: instalar no compila nada.
#   - El paquete ya trae lo delicado resuelto: wrapper con
#     --expose-internals (lo exige el HMR de cordis), pnpm y bubblewrap
#     en PATH, y un parche para el boot de perfiles.
#   - "Always allow" es nativo desde 0.2.2 (onAlways/allowAlways en
#     dsh-client-ui-approval), así que approval-always.mjs quedó
#     obsoleto (sus anclajes ya no existen; no usarlo).
#   - dsh-update dejó de existir: las versiones se actualizan con
#     `nix flake update nixpkgs-unstable`.
#
# Nota: dsh sigue en developer preview. Su estado (perfiles, sesiones,
# credenciales, settings) vive en ~/.dsh (DSH_HOME) y NO lo gestiona Nix.
#===================================================================
{ inputs, pkgs, ... }: let
  # Se usa el pin nixpkgs-dsh (0.2.2-rc.3) y no pkgs-unstable (0.2.1-rc.3):
  # la 0.2.1 NO trae el botón "Always allow" nativo que reemplaza al parche.
  system = pkgs.stdenv.hostPlatform.system;
in {
  home.packages = [ inputs.nixpkgs-dsh.legacyPackages.${system}.deepseek-harness ];
}
