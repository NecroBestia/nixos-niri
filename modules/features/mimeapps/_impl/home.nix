#===================================================================
# MIMEAPPS — Entradas de escritorio y archivo de usuario mutable
#===================================================================
# Los defaults viven en /etc/xdg/mimeapps.list (módulo de sistema).
# NO habilitar xdg.mimeApps: escribe ~/.config/mimeapps.list como
# symlink read-only y rompe "Establecer como predeterminada" en
# Nautilus/GIO.
#===================================================================
{ config, lib, ... }:
{
  warnings = lib.optional config.xdg.mimeApps.enable
    "mimeapps: xdg.mimeApps.enable está activo; eso hace read-only ~/.config/mimeapps.list e impide fijar predeterminadas desde el menú contextual.";

  xdg.desktopEntries = {
    xterm = { name = "XTerm"; exec = "xterm"; noDisplay = true; };
    nvim = {
      name = "Neovim";
      icon = "nvim";
      genericName = "Text Editor";
      exec = "${toString config.home.sessionVariables.TERMINAL} -e nvim %F";
      terminal = false;
      categories = [ "Utility" "TextEditor" ];
      mimeType = [
        "text/plain" "text/markdown" "application/json" "application/xml"
        "application/yaml" "text/x-nix" "text/x-python"
        "application/x-shellscript" "application/toml" "text/rust" "text/css"
      ];
    };
    vim  = { name = "Vim";  exec = "vim";  noDisplay = true; };
    gvim = { name = "GVim"; exec = "gvim"; noDisplay = true; };
  };
}
