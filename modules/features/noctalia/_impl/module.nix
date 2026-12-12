#===================================================================
# NOCTALIA — Shell Wayland (bar, launcher, notifs, wallpaper, temas)
#===================================================================
# Modelo B + E′ (T3.5, aprobado 2026-12-12):
#
#   1. Config curada read-only: common.toml + host.toml se despliegan desde
#      el store. El host.toml incluye al common (autoload = false) y gana
#      sobre él. La GUI NO escribe acá: guarda en
#      ~/.local/state/noctalia/settings.toml (overlay de runtime).
#
#   2. noctalia-capture (solo lectura): exporta el merged y lo compara clave
#      por clave contra common + host para que el usuario promueva a mano lo
#      que quiera conservar y lo commitee. No hay activation ni systemd que
#      escriban el repo.
#
#   3. Artefactos: las plantillas builtin/community escriben únicamente sus
#      outputs dedicados. Ningún hook debe mutar un archivo de Home Manager;
#      los includes/sources se declaran en las features correspondientes.
#      Ver docs/noctalia-apps.md (matriz completa y política por app).
#
# Migración: la activation `noctaliaLegacyCleanup` borra la copia escribible
# que dejaba el modelo A (activation + noctalia-sync). Es transitoria.
#===================================================================
{ config, lib, pkgs, inputs, hostname, ... }:

let
  cfg = config.programs.noctalia;

  # ── Wrapper de dependencias de plugins ───────────────────────────────
  # Un plugin no es un ejecutable que se pueda envolver: corre dentro de
  # Noctalia (Luau) e invoca comandos externos que heredan el PATH del proceso
  # `noctalia`. modules/noctalia-plugins.nix resuelve esos paquetes desde el
  # `dependencies` de cada manifiesto; acá se anteponen al PATH del binario, así
  # los ven el servicio systemd y las instancias lanzadas a mano, sin tocar el
  # PATH global. Con la lista vacía se usa el paquete base sin envolver.
  noctaliaBase = inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default;
  noctaliaWrapperArgs = lib.optionals config.noctaliaPlugins.enable (
    lib.optionals (config.noctaliaPlugins.packages != [ ]) [
      "--prefix"
      "PATH"
      ":"
      (lib.makeBinPath config.noctaliaPlugins.packages)
    ]
    ++ config.noctaliaPlugins.extraWrapperArgs
  );
  noctaliaPackage =
    if noctaliaWrapperArgs == [ ] then
      noctaliaBase
    else
      pkgs.symlinkJoin {
        name = "${lib.getName noctaliaBase}-plugins";
        paths = [ noctaliaBase ];
        nativeBuildInputs = [ pkgs.makeWrapper ];
        postBuild = ''
          wrapProgram $out/bin/noctalia ${lib.escapeShellArgs noctaliaWrapperArgs}
        '';
        meta.mainProgram = "noctalia";
      };

  # Captura manual (B): comando de solo lectura.
  noctaliaCapture = pkgs.writeShellApplication {
    name = "noctalia-capture";
    runtimeInputs = [ cfg.package pkgs.python3 ];
    text = ''
      exec python3 ${../config/scripts/noctalia-capture.py} \
        --base ${../config/common.toml} \
        --host ${../config/hosts/${hostname}.toml} "$@"
    '';
  };
in
{
  imports = [ inputs.noctalia.homeModules.default ];

  config = {
    programs.noctalia = {
      enable = true;
      package = noctaliaPackage;

      systemd.enable = true;

      settings = ../config/common.toml;
    };

    home.packages = [ noctaliaCapture ];

    home.file.".cache/noctalia-symlink-stub".text = ''
      # Stub — deleted after first wallpaper change creates the actual symlink
    '';

    home.file.".config/noctalia/templates/".source = ../config/templates;

    # Host overlay read-only; config.toml (common) queda como include base.
    home.file.".config/noctalia/host.toml".source = ../config/hosts/${hostname}.toml;

    # Transitorio: el modelo A dejaba config.toml como archivo regular
    # escribible. HM necesita la ruta libre para linkear el store.
    home.activation.noctaliaLegacyCleanup = config.lib.dag.entryBefore [ "linkGeneration" ] ''
      noctalia_cfg="${config.xdg.configHome}/noctalia/config.toml"
      if [ -f "$noctalia_cfg" ] && [ ! -L "$noctalia_cfg" ]; then
        rm -f "$noctalia_cfg"
      fi
    '';
  };
}
