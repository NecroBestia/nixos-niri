{ pkgs-unstable, ... }:
{
  # niri no se detecta como GNOME/Plasma: Chromium/Electron elige
  # --password-store=basic y safeStorage no ofrece cifrado (Obsidian lo
  # reporta como "Encryption not available"). Forzamos gnome-libsecret para
  # que use gnome-keyring vía org.freedesktop.secrets.
  home.packages = [
    (pkgs-unstable.obsidian.override {
      commandLineArgs = "--password-store=gnome-libsecret";
    })
  ];
}
