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

  # Plugins de Noctalia gestionados por Nix (modelo "Nix-managed plugins").
  # La fuente es el repo fijado en .tack/pins.toml (inputs.noctalia-plugins);
  # la lista de plugins ACTIVOS vive en [plugins].enabled del TOML del host.
  noctaliaPlugins = {
    enable = true;
    # Paquetes de los comandos que invocan los plugins (file-search necesita
    # fzf find lsblk gdbus mktemp mv wc head rm date xdg-open du).
    packages = with pkgs; [
      fzf
      findutils
      util-linux
      glib
      xdg-utils
      coreutils
    ];
  };

  home.packages = [ ];
}
