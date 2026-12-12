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

  programs.noctalia.settings = ../../../modules/features/noctalia/config/configNotebook.toml;
}
