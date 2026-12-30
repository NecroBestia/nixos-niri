#===================================================================
# NOCTALIA PLUGINS — plugins gestionados por Nix
#===================================================================
# Modelo oficial "Nix-managed plugins":
#   https://docs.noctalia.dev/noctalia/getting-started/nixos/#plugins
#
# 1. FUENTE
#    El repositorio de plugins se fija UNA sola vez en .tack/pins.toml:
#      [inputs.noctalia-plugins]  (type = "fetch" ≈ flake = false)
#    Su rev y hash viven en .tack/pins.lock.json; `tack update` los mueve.
#
# 2. EXPOSICIÓN A NOCTALIA
#    Este módulo genera ~/.config/noctalia/plugins.toml (incluido por
#    host.toml) con esa ruta como fuente `path` de solo lectura. Noctalia lee
#    los plugins directo del store: nunca los descarga ni los modifica.
#
# 3. DEPENDENCIAS
#    Los comandos que invocan los plugins se declaran en `packages`; se pasan
#    a programs.noctalia.extraPackages, que antepone esos paquetes al PATH del
#    binario `noctalia` (no al de la sesión). Los manifiestos no instalan
#    dependencias automáticamente.
#
# DÓNDE EDITAR
#   - Qué plugins están activos: [plugins].enabled en
#     modules/features/noctalia/config/hosts/<host>.toml
#   - Paquetes que necesitan:   noctaliaPlugins.packages en
#     home-manager/hosts/<host>/default.nix
#   - Actualizar plugins:       tack update noctalia-plugins
#===================================================================
{ config, lib, inputs, ... }:

let
  cfg = config.noctaliaPlugins;
in
{
  options.noctaliaPlugins = {
    enable = lib.mkEnableOption "plugins de Noctalia gestionados por Nix";

    packages = lib.mkOption {
      type = lib.types.listOf lib.types.package;
      default = [ ];
      example = lib.literalExpression ''
        with pkgs; [ fzf findutils util-linux glib xdg-utils coreutils ]
      '';
      description = ''
        Paquetes que proveen los comandos que invocan los plugins. Se anteponen
        al PATH del binario `noctalia`, no al de la sesión.
      '';
    };
  };

  config = lib.mkIf cfg.enable {
    # Fuente `path` de solo lectura: inputs.noctalia-plugins es el árbol que
    # tack fija en .tack/pins.lock.json (cada plugin es un subdirectorio del
    # repo con su plugin.toml).
    xdg.configFile."noctalia/plugins.toml".text = ''
      [[plugins.source]]
      name = "community"
      kind = "path"
      location = "${inputs.noctalia-plugins}"
      enabled = true
    '';

    programs.noctalia.extraPackages = cfg.packages;
  };
}
