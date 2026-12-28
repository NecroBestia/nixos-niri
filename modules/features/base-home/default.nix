{ ... }:
{
  flake.homeManagerModules.base-home =
    { pkgs, pkgs-unstable, ... }:
    let
      # opensnitch-ui 1.8.0: move_popup() asume que QScreen.virtualSiblingAt()
      # siempre devuelve una pantalla. En Wayland QCursor.pos() no existe (Qt
      # devuelve (0,0)) y si ninguna salida cubre ese punto, virtualSiblingAt()
      # devuelve None -> AttributeError en showEvent -> la GUI aborta al primer
      # popup. Fix tomado de upstream (commit 662a8e0f, "fix(ui): null-check
      # screen in PromptDialog"), que aún no está en ninguna release.
      opensnitch-ui = pkgs-unstable.opensnitch-ui.overrideAttrs (old: {
        postPatch = (old.postPatch or "") + ''
          substituteInPlace opensnitch/dialogs/prompt/__init__.py --replace-fail \
            'point = self.screen().virtualSiblingAt(QtGui.QCursor.pos()).availableGeometry()' \
            'point = (self.screen().virtualSiblingAt(QtGui.QCursor.pos()) or self.screen()).availableGeometry()'
        '';
      });
    in
    {
      imports = [ ../../../home-manager/shared/default.nix ];

      # Herramientas de shell esenciales (clasificación del inventario).
      home.packages = with pkgs; [
        starship fastfetch tree curl nil
        gh libnotify libreoffice
        playerctl wl-clipboard pavucontrol qalculate-qt
        devenv inter
      ] ++ [ opensnitch-ui ];
    };
}
