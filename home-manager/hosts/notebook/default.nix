#===================================================================
# HOME MANAGER — Notebook
#===================================================================
# Configuración específica del usuario para el ThinkPad.
#===================================================================
{ pkgs, ... }: {
  imports = [
  ];

  home = {
    username = "necro";
    homeDirectory = "/home/necro";
    stateVersion = "26.05";
  };

  home.packages = [ ];  # with pkgs; removido: innecesario en lista vacía y generaba advertencia.

  # Plugins de Noctalia gestionados por Nix (misma fuente que desktop).
  noctaliaPlugins = {
    enable = true;
    # niri y nvim los provee el PATH de la sesión; no hace falta extraPackages.
  };
}
