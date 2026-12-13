#===================================================================
# HOME MANAGER — Desktop
#===================================================================
# Configuración específica del usuario para la PC de sobremesa.
#
# Waybar no se usa (Noctalia v5 reemplaza la barra).
# Los estilos waybar/style.css quedan como referencia.
#===================================================================
{ pkgs, ... }: {
  imports = [
  ];

  home = {
    username = "necro";
    homeDirectory = "/home/necro";
    stateVersion = "26.05";
  };

  # Plugins de Noctalia fijados por Nix (instalación declarativa).
  # El módulo los despliega como fuente "local" de Noctalia (mayor precedencia);
  # la lista de plugins ACTIVOS vive en [plugins].enabled del TOML del flake.
  # Añadir/actualizar: ~/Projects/opencodePlans/noctalia-plugins-declarativos/README.md
  noctaliaPlugins = {
    enable = true;
    # Paquetes que proveen los comandos que invocan los plugins fijados; cada
    # plugin.toml los declara en `dependencies` y el build falla si falta uno.
    #   file-search → fzf find lsblk gdbus mktemp mv wc head rm date xdg-open du
    packages = with pkgs; [
      fzf
      findutils
      util-linux
      glib
      xdg-utils
      coreutils
    ];
    # niri lo provee el sistema, no el wrapper de Noctalia.
    ignoredDependencies = [ "niri" ];
    pins = {
      "nightwatch75/file-search" = {
        url = "https://github.com/noctalia-dev/community-plugins";
        rev = "a4645e83b0340fa9d259729231c94702272e4978";
        hash = "sha256-XPvrTzGeH/kBt4TLYWjVeD6czbya+WX9ZDTE4Lvru18=";
      };
      "raycursive/niri-displays" = {
        url = "https://github.com/noctalia-dev/community-plugins";
        rev = "a4645e83b0340fa9d259729231c94702272e4978";
        hash = "sha256-85KU+FPWx3aEGFWRLy0GG59Aq5lj7itSngbi2BDoZsM=";
      };
    };
  };

  home.packages = [ ];
}
