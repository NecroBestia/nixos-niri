#===================================================================
# NIRI — Compositor Wayland (User-Level)
#===================================================================
# Este módulo configura el entorno de usuario para Niri:
#   - Copia los archivos de configuración (config/) a ~/.config/niri/.
#   - Habilita servicios esenciales para el entorno Wayland.
#
# SERVICIOS:
#   - swayidle: Gestión de inactividad (bloqueo + suspensión).
#     * timeout 600s (10 min): Bloquea la pantalla vía Noctalia.
#     * timeout 1200s (20 min): Suspende el sistema.
#     * before-sleep: Bloquea antes de suspender.
#     * lock: Bloqueo manual.
#   - polkit-gnome: Diálogo de autorización para apps que necesitan
#     permisos del sistema (ej: mount, format).
#   - gnome-keyring: Almacenamiento seguro de contraseñas y claves SSH.
#
# PROGRAMAS:
#   - swaylock: Pantalla de bloqueo compatible con Wayland.
#
# NOTIFICACIONES:
#   Gestionadas por Noctalia (notification.daemon = true en config.toml).
#   No se usa mako ni swaync explícitamente.
#===================================================================
{ config, lib, ... }:

let
  cfg = config.programs.niri;
in {
  options.programs.niri = {
    enable = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Habilita Niri y su entorno Wayland";
    };
  };

  config = lib.mkIf cfg.enable {
    programs = {
      swaylock.enable = true;
    };

    # Archivos individuales en vez de xdg.configFile."niri/" (directorio completo).
    # Con directorio, HM choca contra ~/.config/niri existente en checkLinkTargets
    # incluso con force = true. Archivos individuales evitan la colisión.
    #
    # Modelo B (T3.5): solo noctalia.kdl es un artefacto generado por Noctalia;
    # los otros 7 quedan read-only en el store. config.kdl ya declara el include.
    home.file = {
      ".config/niri/binds.kdl"   = { source = ../config/binds.kdl; };
      ".config/niri/config.kdl"  = { source = ../config/config.kdl; };
      ".config/niri/input.kdl"   = { source = ../config/input.kdl; };
      ".config/niri/layout.kdl"  = { source = ../config/layout.kdl; };
      ".config/niri/outputs.kdl" = { source = ../config/outputs.kdl; };
      ".config/niri/rules.kdl"   = { source = ../config/rules.kdl; };
      ".config/niri/startup.kdl" = { source = ../config/startup.kdl; };
    };

    # Migración modelo A → B: los 8 .kdl eran copias escribibles; los 7 de HM
    # vuelven a ser symlinks al store y noctalia.kdl pasa a artefacto. Corre
    # antes de checkLinkTargets para que HM no aborte por archivos existentes.
    home.activation.niriLegacyCleanup = config.lib.dag.entryBefore [ "checkLinkTargets" ] ''
      niri_dir="${config.home.homeDirectory}/.config/niri"
      for f in input outputs layout startup rules binds config zoom; do
        p="$niri_dir/$f.kdl"
        if [ -e "$p" ] && [ ! -L "$p" ]; then
          rm -f "$p"
        fi
      done
      if [ -L "$niri_dir/noctalia.kdl" ]; then
        rm -f "$niri_dir/noctalia.kdl"
      fi
    '';

    # Bootstrap (no config): niri exige que el include exista al arrancar,
    # antes de que Noctalia genere el tema. Se crea vacío solo si falta.
    home.activation.ensureNoctaliaArtifact = config.lib.dag.entryAfter [ "linkGeneration" ] ''
      kdl="${config.home.homeDirectory}/.config/niri/noctalia.kdl"
      if [ ! -e "$kdl" ]; then
        : > "$kdl"
      fi
    '';

    services = {
      swayidle = {
        enable = true;
        systemdTargets = [ "graphical-session.target" ];
        # ÚNICO gestor de idle del sistema: Noctalia no define
        # [idle.behavior.*] en config.toml / configNotebook.toml (con la tabla
        # vacía sus comportamientos builtin quedan deshabilitados). Antes
        # convivían los dos y se pisaban: swayidle bloqueaba a los 600 s y
        # Noctalia suspendía a los 900 s.
        #   -w                    espera al comando (necesario para
        #                         before-sleep y lock).
        #   power-off/on-monitors acciones DPMS de niri.
        extraArgs = [
          "-w"
          "timeout" "600" "noctalia msg session lock"
          "timeout" "660" "niri msg action power-off-monitors"
          "resume" "niri msg action power-on-monitors"
          "timeout" "1200" "loginctl suspend"
          "before-sleep" "noctalia msg session lock"
          "lock" "noctalia msg session lock"
        ];
      };

      polkit-gnome.enable = true;
      gnome-keyring.enable = true;
    };
  };
}
