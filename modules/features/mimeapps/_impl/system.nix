#===================================================================
# MIMEAPPS — Defaults de sistema para tipos MIME
#===================================================================
# Escribe /etc/xdg/mimeapps.list (solo lectura). El usuario puede
# pisar cualquier tipo desde ~/.config/mimeapps.list (mayor precedencia
# según la spec XDG); ese archivo es propiedad de GIO/Nautilus y no se
# gestiona con Home Manager.
# Tipos canónicos según shared-mime-info 2.4.
#===================================================================
{ ... }:
{
  xdg.mime.defaultApplications = {
    # Navegador
    "x-scheme-handler/http"  = [ "firefox.desktop" ];
    "x-scheme-handler/https" = [ "firefox.desktop" ];
    "text/html"              = [ "firefox.desktop" ];

    # Directorio
    "inode/directory" = [ "org.gnome.Nautilus.desktop" ];

    # Texto y código
    "text/plain"                = [ "nvim.desktop" ];
    "text/markdown"             = [ "nvim.desktop" ];
    "application/json"          = [ "nvim.desktop" ];
    "application/xml"           = [ "nvim.desktop" ];
    "application/yaml"          = [ "nvim.desktop" ];
    "text/x-nix"                = [ "nvim.desktop" ];
    "text/x-python"             = [ "nvim.desktop" ];
    "application/x-shellscript" = [ "nvim.desktop" ];
    "application/toml"          = [ "nvim.desktop" ];
    "text/rust"                 = [ "nvim.desktop" ];
    "text/css"                  = [ "nvim.desktop" ];

    # PDF
    "application/pdf" = [ "org.pwmt.zathura.desktop" "firefox.desktop" ];

    # Imágenes
    "image/png"     = [ "org.nomacs.ImageLounge.desktop" ];
    "image/jpeg"    = [ "org.nomacs.ImageLounge.desktop" ];
    "image/webp"    = [ "org.nomacs.ImageLounge.desktop" ];
    "image/gif"     = [ "org.nomacs.ImageLounge.desktop" ];
    "image/svg+xml" = [ "org.nomacs.ImageLounge.desktop" ];
    "image/bmp"     = [ "org.nomacs.ImageLounge.desktop" ];
    "image/tiff"    = [ "org.nomacs.ImageLounge.desktop" ];

    # Audio
    "audio/mpeg"     = [ "vlc.desktop" ];
    "audio/ogg"      = [ "vlc.desktop" ];
    "audio/flac"     = [ "vlc.desktop" ];
    "audio/vnd.wave" = [ "vlc.desktop" ];
    "audio/mp4"      = [ "vlc.desktop" ];

    # Video
    "video/mp4"        = [ "vlc.desktop" ];
    "video/mpeg"       = [ "vlc.desktop" ];
    "video/x-matroska" = [ "vlc.desktop" ];
    "video/webm"       = [ "vlc.desktop" ];
    "video/vnd.avi"    = [ "vlc.desktop" ];
    "video/quicktime"  = [ "vlc.desktop" ];
  };
}
