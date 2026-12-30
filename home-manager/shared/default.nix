#===================================================================
# HOME MANAGER — Configuración Compartida (Ambos Hosts)
#===================================================================
# Configuración de usuario que aplica tanto a desktop como notebook.
# Cada host tiene su propio archivo home-manager/hosts/<host>/default.nix
# que importa este shared y añade lo específico (como el json de Waybar).
#
# VARIABLES GLOBALES:
#   cursorName, cursorSize, MyTerminal → Cambia aquí
#   y se refleja en cursor, shell, y atajos.
#===================================================================
{ config, pkgs, pkgs-unstable, ... }:
let
  cursorName = "Bibata-Modern-Ice";
  cursorSize = 24;
  MyTerminal = "kitty";

  # Scripts personalizados (spotify, symlinks).
  myScripts = import ../../modules/features/scripts/_impl/scripts.nix { inherit pkgs; };
in {
  nixpkgs.config.allowUnfree = true;

  home = {
    stateVersion = "26.05";

    #-----------------------------------------------------------------
    # SHELL ALIASES
    #-----------------------------------------------------------------
    # hm-switch: Reconstruye Home Manager para el host actual.
    #   $HOSTNAME se expande en el shell (desktop/notebook).
    #   Ejemplo: home-manager switch --flake ~/nixFlake-tack#"necro@desktop"
    #
    # sys-switch: Reconstruye NixOS para el host actual.
    #-----------------------------------------------------------------
    shellAliases = {
      hm-switch = "home-manager switch --flake ~/nixFlake-tack#\"necro@$HOSTNAME\"";
      sys-switch = "sudo nixos-rebuild switch --flake ~/nixFlake-tack#$HOSTNAME";
      nvidia-settings = "nvidia-settings --config='${config.xdg.configHome}/nvidia/settings'";
      # tack resuelve el HEAD de las ramas vía API de GitHub; sin token, el
      # límite anónimo (60/h) devuelve 403. gh ya está autenticado en la keyring.
      tack = ''GH_TOKEN=$(gh auth token 2>/dev/null || true) tack'';
    };

    #-----------------------------------------------------------------
    # CURSOR
    #-----------------------------------------------------------------
    # Bibata-Modern-Ice: Tema de cursor moderno (blanco/hielo).
    # Habilitado tanto para GTK como X11 para consistencia.
    pointerCursor = {
      enable = true; 
      name = cursorName;
      package = pkgs.bibata-cursors;
      size = cursorSize;
      gtk.enable = true;
      x11.enable = true;
    };

    #-----------------------------------------------------------------
    # VARIABLES DE SESIÓN
    #-----------------------------------------------------------------
    # Fuerzan Wayland en todas las apps que lo soporten.
    # QT_QPA_PLATFORM = "wayland;xcb": Prefiere Wayland, fallback X11.
    sessionVariables = {
      XDG_SESSION_TYPE = "wayland";
      XDG_CURRENT_DESKTOP = "niri";
      XDG_SESSION_DESKTOP = "niri";
      QT_QPA_PLATFORM = "wayland;xcb";
      XCURSOR_THEME = cursorName;
      XCURSOR_SIZE = toString cursorSize;
      TERMINAL = MyTerminal;
      GSETTINGS_SCHEMA_DIR = "${pkgs-unstable.gsettings-desktop-schemas}/share/gsettings-schemas/${pkgs-unstable.gsettings-desktop-schemas.pname}-${pkgs-unstable.gsettings-desktop-schemas.version}/glib-2.0/schemas";

      # Redireccion XDG para dotfiles de historial
      HISTFILE = "$XDG_STATE_HOME/bash/history";
      IPYTHONDIR = "$XDG_CONFIG_HOME/ipython";
      NODE_REPL_HISTORY = "$XDG_DATA_HOME/node_repl_history";
      PYTHON_HISTORY = "$XDG_STATE_HOME/python_history";
    };

  };

  #-----------------------------------------------------------------
  # PROGRAMAS
  #-----------------------------------------------------------------
  programs = {
    home-manager.enable = true;

    bash = {
      enable = true;
      enableCompletion = true;
      historyFile = "${config.xdg.stateHome}/bash/history";
    };

    starship = {
      enable = true;              # Prompt minimalista y rápido.
      enableBashIntegration = true;
    };

    direnv = {
      enable = true;
      enableBashIntegration = true;
      nix-direnv.enable = true;
    };

    git = {
      enable = true;
      settings = {
        user.name = "necrobestia";
        user.email = "necrobestiaa@gmail.com";
        credential."https://github.com".helper = [ "" "!${config.home.homeDirectory}/.nix-profile/bin/.gh-wrapped auth git-credential" ];
        credential."https://gist.github.com".helper = [ "" "!${config.home.homeDirectory}/.nix-profile/bin/.gh-wrapped auth git-credential" ];
      };
    };

    ssh = {
      enable = true;
      enableDefaultConfig = false;
      settings."*" = {
        ForwardAgent = false;
        AddKeysToAgent = "no";
        Compression = false;
        ServerAliveInterval = 0;
        ServerAliveCountMax = 3;
        HashKnownHosts = false;
        UserKnownHostsFile = "~/.ssh/known_hosts";
        ControlMaster = "no";
        ControlPath = "~/.ssh/master-%r@%n:%p";
        ControlPersist = "no";
      };
    };

  };

  #-----------------------------------------------------------------
  # FUENTES — Inter para UI, JetBrainsMono NF para terminal/código
  #-----------------------------------------------------------------
  # HM (standalone) escribe ~/.config/fontconfig/fonts.conf y el perfil
  # aporta share/fonts; el sistema ya provee Noto/CJK/emoji y JetBrainsMono.
  fonts.fontconfig = {
    enable = true;
    defaultFonts = {
      sansSerif = [ "Inter" "Noto Sans" "Noto Sans CJK SC" "Noto Color Emoji" ];
      serif = [ "Noto Serif" "Noto Serif CJK SC" "Noto Color Emoji" ];
      monospace = [ "JetBrainsMono Nerd Font Mono" "JetBrainsMono Nerd Font" "Noto Sans Mono" ];
      emoji = [ "Noto Color Emoji" ];
    };
  };

  #-----------------------------------------------------------------
  # APARIENCIA (GTK + Qt + DConf)
  #-----------------------------------------------------------------
  # Noctalia maneja colores GTK vía template builtin (noctalia.css). HM
  # despliega gtk.css read-only que solo importa el artefacto, más la fuente
  # y el tema de iconos. Papirus-Dark se usa en GTK y Qt (qtctSettings).
  gtk = {
    enable = true;
    colorScheme = "dark";
    font = { name = "Inter"; size = 11; };
    iconTheme = { name = "Papirus-Dark"; package = pkgs.papirus-icon-theme; };
  };

  # Modelo B (T3.5): gtk.css es de HM y solo importa el artefacto generado
  # por Noctalia (noctalia.css); el hook de la plantilla ya no lo toca.
  home.file.".config/gtk-3.0/gtk.css".text = "@import url(\"noctalia.css\");";
  home.file.".config/gtk-4.0/gtk.css".text = "@import url(\"noctalia.css\");";

  # Qt dinámico vía qt5ct/qt6ct: el template builtin `qt` de Noctalia genera
  # colors/noctalia.conf para ambos; qtct lo carga con custom_palette=true.
  # Fusion + la paleta de qtct evita depender de adwaita-qt. QT_QPA_PLATFORMTHEME
  # queda en qt5ct; el plugin de qt6ct registra las claves ["qt6ct","qt5ct"].
  qt = {
    enable = true;
    platformTheme.name = "qtct";
    qt5ctSettings = {
      Appearance = {
        style = "Fusion";
        custom_palette = true;
        color_scheme_path = "${config.xdg.configHome}/qt5ct/colors/noctalia.conf";
        standard_dialogs = "xdgdesktopportal";
        icon_theme = "Papirus-Dark";
      };
      Fonts = {
        general = ''"Inter,11"'';
        fixed = ''"JetBrainsMono Nerd Font Mono,11"'';
      };
    };
    qt6ctSettings = {
      Appearance = {
        style = "Fusion";
        custom_palette = true;
        color_scheme_path = "${config.xdg.configHome}/qt6ct/colors/noctalia.conf";
        standard_dialogs = "xdgdesktopportal";
        icon_theme = "Papirus-Dark";
      };
      Fonts = {
        general = ''"Inter,11"'';
        fixed = ''"JetBrainsMono Nerd Font Mono,11"'';
      };
    };
  };

  #-----------------------------------------------------------------
  # SERVICIOS DE USUARIO
  #-----------------------------------------------------------------
  services = {
    # udiskie: Montaje automático de discos extraíbles.
    #   No requiere sudo, notifica con Noctalia.
    udiskie = { enable = true; automount = true; notify = true; tray = "auto"; };
  };

  #-----------------------------------------------------------------
  # XDG — Directorios de Usuario
  #-----------------------------------------------------------------
  xdg = {
    # xdg-user-dirs: nombres de carpetas en inglés (Downloads, Documents, etc.)
    userDirs = {
      enable = true;
      createDirectories = true;
    };
  };

  #-----------------------------------------------------------------
  # DOTFILES — Enlaces Simbólicos
  #-----------------------------------------------------------------
  # Conectan los archivos de configuración (en config/) con sus
  # ubicaciones esperadas (~/.config/).
  #-----------------------------------------------------------------
  # SIOYEK + NOCTALIA — Por qué el `source` va declarado acá
  #-----------------------------------------------------------------
  # El community template "sioyek" de Noctalia genera el tema en
  # ~/.config/sioyek/themes/noctalia.config y después intenta cargarlo con:
  #   grep -Eq '^source .*sioyek/themes/noctalia.config$' prefs_user.config \
  #     || printf '\nsource %s\n' "$file" >> prefs_user.config
  # Como prefs_user.config es un symlink read-only al store, ese append
  # fallaba con "Permission denied" en el post_hook y el tema nunca se
  # aplicaba. Solución (la que documenta Noctalia para configs declarativos):
  # declarar la línea `source` en config/sioyek/prefs_user.config, al final
  # del archivo — así el grep la encuentra, no hay append, y el tema
  # sobreescribe los colores previos porque en Sioyek gana la última
  # asignación. Al deshabilitar la plantilla, quitar esa línea a mano.
  #-----------------------------------------------------------------
  home.file = {

    # Thumbnailer para PDF (pdftoppm viene con poppler-utils)
    # Flags clave:
    #   -singlefile | Solo primera página (antes renderizaba todas → lento)
    #   -f 1 -l 1   | Refuerza página única
    #   sh wrapper  | Saca .png de %o porque pdftoppm lo agrega solo
    ".local/share/thumbnailers/pdf-thumbnailer.thumbnailer".text = ''
      [Thumbnailer Entry]
      TryExec=pdftoppm
      Exec=sh -c 'exec pdftoppm -png -scale-to 1024 -singlefile -f 1 -l 1 "$1" "$(dirname "$2")/$(basename "$2" .png)"' -- %i %o
      MimeType=application/pdf;
    '';

  };

  #-----------------------------------------------------------------
  # MÓDULOS DE HOME MANAGER
  #-----------------------------------------------------------------
  # KITTY.CONF — Intencionalmente NO hacemos writable
  #-----------------------------------------------------------------
  # El builtin template de Noctalia para kitty ejecuta un apply.sh cuyo
  # comportamiento depende de si kitty.conf tiene permiso de escritura:
  #
  #   [ -w kitty.conf ] → kitty +kitten themes --reload-in=all noctalia
  #                       (cuelga: hace DNS a codeload.github.com, sin TTY)
  #
  #   [ ! -w kitty.conf ] → kitty +runpy "reload_conf_in_all_kitties()"
  #                       (funciona: usa el socket IPC de kitty en background)
  #
  # Como HM despliega kitty.conf como symlink al nix store (read-only),
  # apply.sh toma SIEMPRE la rama fallback que funciona. NO reemplazamos
  # el symlink con un archivo escribible — eso rompería la recarga.
  #
  # El wallpaper_changed hook en common.toml también envía SIGUSR1 (~2s
  # después del cambio) como respaldo adicional.
  #-----------------------------------------------------------------
  imports = [
    # Neovim movido a modules/features/nvim.

  ];
}
