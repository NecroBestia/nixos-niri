#===================================================================
# BTOP — Monitor de recursos con tema dinámico de Noctalia
#===================================================================
# btop.conf es read-only (HM); color_theme = "noctalia" apunta al artefacto
# ~/.config/btop/themes/noctalia.theme que regenera la plantilla user
# `btop` de Noctalia (modules/features/noctalia/config/templates/btop.theme).
# save_config_on_exit = false para que btop no intente persistir cambios en
# un archivo read-only (todo cambio de config se hace en este archivo).
#===================================================================
{ pkgs, ... }:
{
  home.packages = [ pkgs.btop ];

  # force: reemplaza el btop.conf local preexistente por el symlink al store.
  home.file.".config/btop/btop.conf" = {
    source = ../config/btop.conf;
    force = true;
  };
}
