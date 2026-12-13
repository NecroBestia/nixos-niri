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

  # Plugins de Noctalia fijados por Nix (misma fuente que desktop).
  noctaliaPlugins = {
    enable = true;
    ignoredDependencies = [ "niri" "nvim" ];
    pins = {
      "raycursive/niri-displays" = {
        url = "https://github.com/noctalia-dev/community-plugins";
        rev = "a4645e83b0340fa9d259729231c94702272e4978";
        hash = "sha256-85KU+FPWx3aEGFWRLy0GG59Aq5lj7itSngbi2BDoZsM=";
      };
      "ashur-d/nvim-projects" = {
        url = "https://github.com/noctalia-dev/community-plugins";
        rev = "a4645e83b0340fa9d259729231c94702272e4978";
        hash = "sha256-sybzPzrL1TjVnYzg0VZo8qNV67wEtaIE9QuQH6ZKLIs=";
      };
    };
  };
}
