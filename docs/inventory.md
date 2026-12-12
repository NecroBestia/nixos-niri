# Inventario de paquetes y configuraciones

Rutas de origen actualizadas a features (fases 1-2). Fase 4: cada paquete no esencial vive en `modules/features/<app>/_impl/home.nix`; la columna "Archivo origen" conserva el origen histórico.

Generado desde las listas **evaluadas** (`nix eval`) del baseline `pre-tack`; no desde `rg`.

Totales: sistema 219 (desktop) / 203 (notebook); HM 63 / 63. Cada paquete aparece una vez;
la columna Host(s) indica dónde está instalado y Fase decide el destino de la migración.

| Paquete | Attr | Pin/origen | Clase | Host(s) | Archivo origen | Config/dotfiles | Override/nota | Fase |
|---|---|---|---|---|---|---|---|---|
| acl-2.4.0 | acl | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| adwaita-icon-theme-50.0 | adwaita-icon-theme | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| adwaita-qt-1.4.2 | adwaita-qt | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| apparmor-bin-utils-4.1.7 | apparmor-bin-utils | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| apparmor-utils-4.1.7 | apparmor-utils | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| attr-2.6.0 | attr | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| bash-interactive-5.3p9 | bash-interactive | nixpkgs | sistema+home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| bcache-tools-1.1 | bcache-tools | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| bibata-cursors-2.0.7 | bibata-cursors | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| bind-9.20.30 | bind | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| blueman-2.4.6 | blueman | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| bluez-5.86 | bluez | nixpkgs | sistema | desktop/notebook | modules/features/noctalia/_impl/plugins.nix | — |  | 4 |
| brightnessctl-0.5.1 | brightnessctl | nixpkgs | sistema | notebook | nixos/hosts/notebook/configuration.nix | — |  | 4 |
| btop-1.4.7 | btop | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | Monitor; esencial; T2.8 | 2 |
| bzip2-1.0.8 | bzip2 | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| codex-0.164.0 | codex | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| colloid-icon-theme-2025-07-19 | colloid-icon-theme | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| coreutils-full-9.11 | coreutils-full | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| cpio-2.15 | cpio | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| curl-8.23.0 | curl | nixpkgs | sistema+home | desktop/notebook | modules/features/nvim/_impl/home.nix (+1) | — |  | base |
| dbus-1.16.2 | dbus | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| dbus-broker-37 | dbus-broker | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| dconf-0.49.0 | dconf | nixpkgs | sistema | desktop/notebook | home-manager/shared/default.nix | — |  | 4 |
| ddcutil-2.2.7 | ddcutil | nixpkgs | sistema | desktop | nixos/hosts/desktop/configuration.nix | — |  | 4 |
| deepseek-harness-0.2.2-rc.3 | deepseek-harness | dsh | home | desktop/notebook | flake.nix | — |  | 2 |
| devenv-2.1.2 | devenv | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — | Entornos dev declarativos; feature/base-home en T2.8 | 2 |
| diffutils-3.12 | diffutils | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| direnv-2.37.1 | direnv | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | base |
| dive-0.13.1 | dive | nixpkgs | sistema | desktop | nixos/modules/containers.nix | — |  | 4 |
| docker-compose-5.4.0 | docker-compose | nixpkgs | sistema | desktop | nixos/modules/containers.nix | — |  | 4 |
| dosfstools-4.2 | dosfstools | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| dummy-xdg-mime-dirs1 | dummy-xdg-mime-dirs | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| dummy-xdg-mime-dirs2 | dummy-xdg-mime-dirs | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| e2fsprogs-1.47.4 | e2fsprogs | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| fastfetch-2.63.1 | fastfetch | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | base |
| ffmpegthumbnailer-2.3.0 | ffmpegthumbnailer | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| findutils-4.10.0 | findutils | nixpkgs | sistema | desktop/notebook | home-manager/hosts/desktop/default.nix (+1) | — |  | 4 |
| firefox-158.0.1 | firefox | unstable | home | desktop/notebook | flake.nix (+2) | — | pkgs-unstable; T2.7 | 2 |
| flatpak-1.18.4 | flatpak | nixpkgs | sistema | desktop/notebook | modules/features/scripts/_impl/scripts.nix (+1) | — |  | 4 |
| fontconfig-2.17.1 | fontconfig | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| freecad-wrapped | freecad-wrapped | nixpkgs | sistema | desktop | nixos/modules/freecad.nix | — |  | 4 |
| fuse-2.9.9 | fuse | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| fuse-3.17.4 | fuse | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| fwupd-2.1.4 | fwupd | nixpkgs | sistema | notebook | nixos/hosts/notebook/configuration.nix | — |  | 4 |
| gamemode-1.8.2 | gamemode | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| gamescope | gamescope | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| gawk-5.4.1 | gawk | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| getconf-glibc-2.42-103 | getconf-glibc | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| getent-glibc-2.42-103 | getent-glibc | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gh-2.103.3 | gh | nixpkgs | home | desktop/notebook | modules/features/opencode/_impl/home.nix (+1) | — | CLI GitHub; esencial shell; T2.8 | 2 |
| git-2.54.0 | git | nixpkgs | sistema+home | desktop/notebook | modules/features/noctalia/_impl/plugins.nix (+4) | — |  | base |
| glibc-2.42-103 | glibc | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| glibc-locales-2.42-103 | glibc-locales | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gnome-autoar-0.4.5 | gnome-autoar | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| gnome-desktop-44.5 | gnome-desktop | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| gnome-keyring-50.0 | gnome-keyring | nixpkgs | sistema | desktop/notebook | modules/features/niri/_impl/home.nix | — |  | 4 |
| gnugrep-3.12 | gnugrep | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gnused-4.10 | gnused | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gnutar-1.35 | gnutar | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gvfs-1.60.3 | gvfs | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| gvim.desktop | gvim.desktop | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| gzip-1.14 | gzip | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| hdparm-9.65 | hdparm | nixpkgs | sistema | desktop | nixos/hosts/desktop/configuration.nix | — |  | 4 |
| hicolor-icon-theme-0.18 | hicolor-icon-theme | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| hm-session-vars.sh | home-manager | nixpkgs | home | desktop/notebook | flake.nix (+7) | — |  | base |
| home-configuration-reference-manpage | home-manager | nixpkgs | home | desktop/notebook | flake.nix (+7) | — |  | base |
| home-manager | home-manager | nixpkgs | home | desktop/notebook | flake.nix (+7) | — |  | base |
| hostname-hostname-debian-3.25 | hostname-hostname-debian | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| htop-3.5.1 | htop | nixpkgs | sistema | desktop/notebook | nixos/hosts/shared/default.nix | — |  | base |
| iceauth-1.0.10 | iceauth | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| index.theme | index.theme | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| iproute2-7.0.0 | iproute2 | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| iptables-1.8.13 | iptables | nixpkgs | sistema | desktop/notebook | nixos/modules/firewall.nix | — |  | 4 |
| iputils-20250605 | iputils | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| jack-libs | jack-libs | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| kbd-2.9.0 | kbd | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| kdenlive-wrapped | kdenlive-wrapped | nixpkgs | home | desktop/notebook | home-manager/modules/kdenlive.nix | — |  | 4 |
| kexec-tools-2.0.32 | kexec-tools | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| kitty-0.49.1 | kitty | nixpkgs | home | desktop/notebook | flake.nix (+2) | config/kitty |  | 2 |
| kmod-31 | kmod | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| krita-6.0.4.1 | krita | nixpkgs | home | desktop/notebook | flake.nix | — |  | 4 |
| less-692 | less | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| libcap-2.77 | libcap | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| libnotify-0.8.8 | libnotify | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | Notificaciones; esencial; T2.8 | 2 |
| libreoffice-25.8.5.2-wrapped | libreoffice | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | App esencial; T2.8/T4 | 2 |
| libressl-4.2.1 | libressl | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| librewolf-158.0.1-1 | librewolf | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| libvirt-12.2.0 | libvirt | nixpkgs | sistema | desktop | nixos/modules/firewall.nix | — |  | 4 |
| linux-pam-1.7.2 | linux-pam | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| lvm2-2.03.39 | lvm2 | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| man-db-2.13.1 | man-db | nixpkgs | sistema+home | desktop/notebook | (evaluado; sin token directo) | — |  | base |
| mkpasswd-5.6.6 | mkpasswd | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| modemmanager-1.24.2 | modemmanager | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| mtools-4.0.49 | mtools | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| mupdf-1.27.2 | mupdf | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | 2 |
| nano-9.2 | nano | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nautilus-50.3.1 | nautilus | nixpkgs | sistema | desktop/notebook | nixos/modules/fileManager.nix | — |  | 4 |
| nautilus-python-4.1.0 | nautilus-python | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| ncurses-6.6 | ncurses | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| neovim-isolated | neovim | unstable | home | desktop/notebook | flake.nix (+1) | config/nvim |  | 2 |
| network-manager-applet-1.36.0 | network-manager-applet | nixpkgs | sistema | notebook | (evaluado; sin token directo) | — |  | 4 |
| networkmanager-1.56.0 | networkmanager | nixpkgs | sistema | desktop/notebook | nixos/hosts/shared/default.nix | — |  | 4 |
| nil-2025-06-13 | nil | nixpkgs | home | desktop/notebook | modules/features/nvim/_impl/home.nix (+1) | — |  | base |
| niri-26.04 | niri | unstable | sistema | desktop/notebook | flake.nix (+9) | config/niri |  | 4 |
| niri-symlinks | scripts | nixpkgs | home | desktop/notebook | modules/features/noctalia/_impl/module.nix (+1) | — |  | 2 |
| nix-2.34.9 | nix | nixpkgs | sistema | desktop/notebook | modules/features/dsh/_impl/home.nix (+5) | — |  | 4 |
| nix-bash-completions-0.6.8 | nix-bash-completions | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nix-info | nix-info | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-build-vms | nixos-build-vms | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-configuration-reference-manpage | nixos-configuration-reference-manpage | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-enter | nixos-enter | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-firewall-tool | nixos-firewall-tool | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-generate-config | nixos-generate-config | nixpkgs | sistema | desktop/notebook | nixos/hosts/desktop/hardware-configuration.nix (+1) | — |  | 4 |
| nixos-help | nixos-help | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-icons-0-unstable-2025-06-28 | nixos-icons | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-install | nixos-install | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-manual-html | nixos-manual-html | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-option | nixos-option | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-rebuild-ng-26.05 | nixos-rebuild-ng | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| nixos-version | nixos-version | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| noctalia-5.4.0 | noctalia | nixpkgs | home | notebook | flake.nix (+7) | — |  | 4 |
| noctalia-plugins | noctaliaPlugins | noctalia | home | desktop | home-manager/hosts/desktop/default.nix (+1) | config/noctalia | Plugins Noctalia pinneados; T2.2 | 2 |
| noctalia-sync | noctalia-sync | noctalia | home | desktop/notebook | modules/features/noctalia/_impl/module.nix | config/noctalia | Script de sync; T2.2; se rediseña en T3.6 | 2 |
| nomacs-3.22.1 | nomacs | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | 4 |
| nvidia-settings-570.195.03 | nvidia-settings | nixpkgs | sistema | desktop | home-manager/shared/default.nix | — |  | 4 |
| nvidia-x11-570.195.03 | nvidia-x11 | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| nvim.desktop | nvim.desktop | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | 4 |
| obsidian-1.14.5 | obsidian | nixpkgs | home | desktop/notebook | flake.nix | — |  | 4 |
| opencode-wrapped-2.4.4 | opencode-wrapped | opencode | home | desktop/notebook | (evaluado; sin token directo) | — |  | 2 |
| openresolv-3.17.4 | openresolv | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| opensnitch-ui-1.8.0 | opensnitch-ui | unstable | home | desktop/notebook | home-manager/shared/default.nix | — | Override en shared:21-40 (patch virtualSiblingAt, upstream 662a8e0f) | 2 |
| openssh-10.6p1 | openssh | nixpkgs | sistema | desktop/notebook | nixos/modules/services.nix | — |  | 4 |
| OpenTabletDriver-0.6.7 | OpenTabletDriver | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| osu-lazer-2026.1005.0 | osu-lazer | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| papirus-icon-theme-20250501 | papirus-icon-theme | nixpkgs | sistema | desktop/notebook | nixos/hosts/shared/default.nix | — |  | base |
| patch-2.8 | patch | nixpkgs | sistema | desktop/notebook | modules/features/opencode/_impl/home.nix | — |  | 4 |
| pavucontrol-6.2 | pavucontrol | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | Mezclador audio; esencial; T2.8 | 2 |
| perl-5.42.3 | perl | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| pipewire-1.6.6 | pipewire | nixpkgs | sistema | desktop/notebook | nixos/modules/audio.nix | — |  | 4 |
| playerctl-2.4.1 | playerctl | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | Control multimedia; esencial; T2.8 | 2 |
| podman-5.8.9 | podman | nixpkgs | sistema | desktop | nixos/modules/containers.nix | — |  | 4 |
| podman-compose-1.5.0 | podman-compose | nixpkgs | sistema | desktop | nixos/modules/containers.nix | — |  | 4 |
| podman-docker-compat-5.8.9 | podman-docker-compat | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| podman-tui-1.11.1 | podman-tui | nixpkgs | sistema | desktop | nixos/modules/containers.nix | — |  | 4 |
| polkit-127 | polkit | nixpkgs | sistema | desktop/notebook | home-manager/shared/default.nix | — |  | 4 |
| poppler-utils-26.10.0 | poppler-utils | nixpkgs | sistema | desktop/notebook | home-manager/shared/default.nix (+1) | — |  | 4 |
| power-profiles-daemon-0.30 | power-profiles-daemon | nixpkgs | sistema | notebook | nixos/hosts/notebook/configuration.nix | — |  | 4 |
| powertop-2.15 | powertop | nixpkgs | sistema | notebook | nixos/hosts/notebook/configuration.nix | — |  | 4 |
| procps-4.0.6 | procps | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| python3.13-nautilus-open-any-terminal-0.8.1 | python3.13-nautilus-open-any-terminal | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| qalculate-qt-5.10.0 | qalculate-qt | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — | Calculadora; esencial; T2.8 | 2 |
| qemu-host-cpu-only-10.2.4 | qemu-host-cpu-only | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| rsync-3.5.0 | rsync | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| rtkit-0.14 | rtkit | nixpkgs | sistema | desktop/notebook | nixos/modules/audio.nix | — |  | 4 |
| sddm-astronaut-0-unstable-2026-05-12 | sddm-astronaut | nixpkgs | sistema | desktop/notebook | nixos/modules/displayManager.nix | — |  | 4 |
| sddm-wrapped | sddm-wrapped | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| setxkbmap-1.3.4 | setxkbmap | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| shadow-4.19.4 | shadow | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| shared-mime-info-2.4 | shared-mime-info | nixpkgs | sistema+home | desktop/notebook | nixos/modules/fileManager.nix | — |  | base |
| sioyek-wrapped | sioyek-wrapped | nixpkgs | home | desktop/notebook | modules/features/sioyek/_impl/home.nix | — |  | 4 |
| sound-theme-freedesktop-0.8 | sound-theme-freedesktop | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| spice-vdagent-0.23.0 | spice-vdagent | nixpkgs | sistema | desktop | nixos/modules/vm.nix | — |  | 4 |
| spotatui-0.46.0 | spotatui | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| spotify-startup | scripts | nixpkgs | home | desktop/notebook | modules/features/noctalia/_impl/module.nix (+1) | — |  | 2 |
| spotifyd-0.4.2 | spotifyd | unstable | home | desktop/notebook | modules/features/spotifyd/_impl/home.nix | — | Usa `hostname` + `pkgs-unstable`; feature en T2.9 | 2 |
| starship-1.25.1 | starship | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | 2 |
| steam-1.0.0.85 | steam | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| steam-gamescope | steam-gamescope | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| steam-run-1.0.0.85 | steam-run | nixpkgs | sistema | desktop | (evaluado; sin token directo) | — |  | 4 |
| strace-7.3 | strace | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| sudo-1.9.17p2 | sudo | nixpkgs | sistema | desktop/notebook | modules/features/noctalia/_impl/plugins.nix (+1) | — |  | 4 |
| swayidle-1.9.0 | swayidle | nixpkgs | home | desktop/notebook | modules/features/niri/_impl/home.nix (+1) | — |  | 4 |
| swaylock-1.8.5 | swaylock | nixpkgs | home | desktop/notebook | modules/features/niri/_impl/home.nix | — |  | 4 |
| syncthing-2.1.3 | syncthing | nixpkgs | sistema | desktop/notebook | nixos/modules/services.nix | — |  | 4 |
| systemd-260.5 | systemd | nixpkgs | sistema | desktop/notebook | modules/features/noctalia/_impl/module.nix (+1) | — |  | 4 |
| tailscale-1.98.10 | tailscale | nixpkgs | sistema | desktop/notebook | nixos/modules/services.nix | — |  | 4 |
| texinfo-interactive-7.2 | texinfo-interactive | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| time-1.10 | time | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| tree-2.3.2 | tree | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | base |
| udisks-2.11.2 | udisks | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| upower-1.91.4 | upower | nixpkgs | sistema | notebook | nixos/hosts/notebook/configuration.nix | — |  | 4 |
| util-linux-2.42.4 | util-linux | nixpkgs | sistema | desktop/notebook | home-manager/hosts/desktop/default.nix (+1) | — |  | 4 |
| vim-9.2.0541 | vim | nixpkgs | sistema | desktop/notebook | modules/features/nvim/_impl/home.nix (+2) | — |  | base |
| vim.desktop | vim.desktop | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| virt-manager-5.1.0 | virt-manager | nixpkgs | sistema | desktop | nixos/modules/vm.nix | — |  | 4 |
| vlc-3.0.24 | vlc | nixpkgs | home | desktop/notebook | home-manager/shared/default.nix | — |  | 4 |
| vscodium-1.140.06880 | vscodium | nixpkgs | home | desktop/notebook | flake.nix | — |  | 4 |
| wget-1.25.0 | wget | nixpkgs | sistema | desktop/notebook | modules/features/nvim/_impl/home.nix (+1) | — |  | base |
| which-2.23 | which | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| wireplumber-0.5.14 | wireplumber | nixpkgs | sistema | desktop/notebook | nixos/modules/audio.nix | — |  | 4 |
| wl-clipboard-2.3.0 | wl-clipboard | nixpkgs | home | desktop/notebook | modules/features/nvim/_impl/home.nix (+1) | — | Portapapeles Wayland; esencial; T2.8 | 2 |
| wolfram-engine-15.0.0 | wolfram-engine | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — | Override unfree; T4.3 | 4 |
| wpa_supplicant-2.12 | wpa_supplicant | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| X11-fonts | X11-fonts | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xauth-1.1.5 | xauth | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xdg-desktop-portal-1.20.4 | xdg-desktop-portal | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xdg-desktop-portal-gnome-50.0 | xdg-desktop-portal-gnome | nixpkgs | sistema | desktop/notebook | nixos/modules/services.nix | — |  | 4 |
| xdg-desktop-portal-gtk-1.15.3 | xdg-desktop-portal-gtk | nixpkgs | sistema | desktop/notebook | nixos/modules/services.nix | — |  | 4 |
| xdg-user-dirs-0.20 | xdg-user-dirs | nixpkgs | sistema+home | desktop/notebook | home-manager/shared/default.nix (+2) | — |  | base |
| xdg-utils-1.2.1 | xdg-utils | nixpkgs | sistema | desktop/notebook | home-manager/hosts/desktop/default.nix (+1) | — |  | 4 |
| xf86-input-evdev-2.11.0 | xf86-input-evdev | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xf86-input-libinput-1.5.0 | xf86-input-libinput | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xinput-1.6.4 | xinput | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xlsclients-1.1.5 | xlsclients | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xorg-server-21.1.24 | xorg-server | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xournalpp-1.3.8 | xournalpp | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xprop-1.2.8 | xprop | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xrandr-1.5.4 | xrandr | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xrdb-1.2.2 | xrdb | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xset-1.2.5 | xset | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xsetroot-1.1.3 | xsetroot | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xterm.desktop | xterm.desktop | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| xwayland-satellite-0.8.3 | xwayland-satellite | nixpkgs | sistema | desktop/notebook | nixos/modules/niri.nix | — |  | 4 |
| xz-5.8.4 | xz | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| zathura-with-plugins-2026.05.20 | zathura-with-plugins | nixpkgs | home | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| zstd-1.5.7 | zstd | nixpkgs | sistema | desktop/notebook | (evaluado; sin token directo) | — |  | 4 |
| obs (no instalado) | obs | — | — | — | home-manager/modules/obs.nix | — | MUERTO/NO INSTALADO: home-manager/modules/obs.nix no está importado | muerto |
| pdf-thumbnailer (home.file) | pdf-thumbnailer | nixpkgs | home(file) | desktop+notebook | home-manager/shared/default.nix:316 | thumbnailer PDF | home.file .local/share/thumbnailers (shared:316); base-home | base |

## Notas de clasificación

- **base**: herramienta de sistema o shell imprescindible; se queda en `base`/`base-home` o se mueve con las features de sistema en fase 3.
- **2**: app esencial de uso diario con o sin config; feature propia en fase 2.
- **4**: resto de apps; feature propia en fase 4.
- Los paquetes de sistema se mueven con su módulo (`_impl/system.nix`) en fase 3; `base` en esta tabla indica que no salen del sistema base.
- `obs` queda marcado como muerto: `home-manager/modules/obs.nix` no está importado en ningún host.
- Overrides/notas relevantes: `opensnitch-ui` (parche upstream en `shared:21-40`), `spotifyd` (hostname+unstable), `zoom` (virtual camera solo desktop), `wolfram-engine` (unfree).
- `pdf-thumbnailer` no es paquete: es una entrada `home.file` (`shared:316`); se lista para no perderla al vaciar el dump.
