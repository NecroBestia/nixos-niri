# Debugging — protocolo y playbooks

## Protocolo (causa raíz primero)

1. **Reproducir** con el comando mínimo y guardar salida completa:
   `nix build .#... 2>&1 | tee /tmp/repro.log`.
2. **Leer el error real**, no el último frame: `--show-trace` para errores de
   evaluación; `journalctl -u <servicio> -b` para runtime; `nix log <drv>` para
   fallos de build; `nix-store --query --tree` si es un problema de dependencias.
3. **Formular una hipótesis** y verificarla con una prueba que falle si es
   falsa (un `nix eval` acotado, un `grep`, un build de un solo output).
4. **Corregir la causa**, no el síntoma. Si el plan/estructura es el problema,
   registrar el ruling en `docs/decisions.md` y en el ledger.
5. **Re-verificar** ambos hosts cuando el cambio toca módulos compartidos y
   dejar la suite en verde antes de commitear.

Nunca `git add -A && nix build` a ciegas: los flakes ignoran archivos sin
trackear; un archivo nuevo ausente en el store produce errores engañosos.

## Playbooks

### infinite recursion

Síntoma: `error: infinite recursion encountered` al evaluar. Causas típicas:
un módulo que lee `config.<su propia opción>` sin `mkDefault`/`mkIf`, o
`imports` que se referencian mutuamente entre `modules/features`.

- Aislar con `nix eval .#nixosConfigurations.desktop.config.<opción> --show-trace`.
- En features, declarar opciones en `_impl/` y consumirlas con `config = lib.mkIf ...`;
  no leer la opción desde el mismo `let` que la define.
- Si aparece al mergear `flake.homeManagerModules`, revisar que solo el
  `default.nix` de la feature declare `flake.*` (import-tree no debe ver helpers).

### unfree

Síntoma: `Package ... has an unfree license`. Cada instancia de `pkgs` necesita
su propio `config.allowUnfree`: `nixosSystem` usa `nixpkgs.config.allowUnfree`
en `nixos/hosts/shared/default.nix`; las HM configs importan `inputs.nixpkgs`
y `inputs.unstable` con `config.allowUnfree = true` en `modules/hosts/home.nix`.
Si un paquete unfree entra por un input nuevo (p. ej. wolfram), verificar la
instancia que lo consume, no solo `pkgs-unstable`.

### home.file

Síntoma: `Existing file '...' would be clobbered` o un symlink que una app no
puede escribir. Reglas:

- HM linkea al store (read-only). Si una app necesita escribir, el archivo debe
  ser un artefacto generado en un path XDG propio, no un `home.file`.
- `force = true` reemplaza lo que haya en disco; usarlo solo donde ya existía
  (niri) o como migración documentada.
- Un archivo regular previo bloquea el link: limpiar con una activation
  transitoria (ver `noctaliaLegacyCleanup`) y volver a switch.
- Para directorios completos puede haber colisiones; preferir archivos
  individuales.

### noctalia

- La GUI escribe `~/.local/state/noctalia/settings.toml` y **gana** sobre la
  config curada. Si un ajuste no aplica, `noctalia-capture` muestra el diff;
  limpiar la clave del overlay.
- `noctalia config validate <dir>` valida un directorio de TOMLs sin sesión.
- Si un tema no se regenera: `noctalia msg templates-apply`; revisar que el
  output no caiga sobre un `home.file` (sioyek, kitty, gtk, niri son los casos
  históricos).
- Un hook que falla suele dejar el artefacto viejo; el log de Noctalia está en
  `journalctl --user -u noctalia` o en la sesión de niri.

### NVIDIA

- `nvidia-smi` falla o pantalla negra: verificar `uname -r` (debe ser
  6.18.x; hoy 6.18.70 de `linuxPackages_6_18` en nixpkgs 26.11, D19) y que el
  driver 570.195.03 sea el del pin; kernel y driver se mueven juntos.
- Wayland: `nvidia_drm.modeset=1` y `fbdev=1` están en el módulo nvidia;
  no cargar módulos nvidia en initrd (documentado en el módulo).
- Greeter negro: SDDM usa `QT_QUICK_BACKEND=software`; si persiste, probar
  `systemctl restart display-manager` y revisar `journalctl -u sddm`.
- Tras un cambio de driver, reconstruir ambos hosts aunque solo desktop lo use:
  el módulo es host-specific y un error de evaluación rompe el flake entero.

### rollback

- Sistema: `sudo nixos-rebuild switch --rollback` o elegir la generación
  anterior en el bootloader.
- Home Manager: `home-manager generations` y
  `home-manager switch --switch-generation <N>`.
- Fallback total: `sudo nixos-rebuild switch --flake ~/nixFlake#desktop`.
- El repo no se toca durante un rollback: `git status` debe seguir limpio.
- Si el rollback es por un pin, `tack undo` revierte el último update; el
  commit de pins se revierte con git.

### apps que se cierran al reiniciar Noctalia

Si Firefox/Electron/Nautilus mueren al hacer `hm-switch` o cambiar la config de
Noctalia, revisar el cgroup: `systemctl --user status noctalia.service` muestra
las apps lanzadas desde el launcher como hijas. Con `KillMode=control-group`
(default) el restart de la unidad las mata. La feature fija
`KillMode=process`; si vuelve a aparecer, comprobar
`systemctl --user show noctalia.service -p KillMode` y que el override siga en
`modules/features/noctalia/_impl/module.nix`.

Caso observado (2026-12-13): `KillMode` volvía a `control-group` **aunque el
módulo lo fijaba**, porque la generación activa no era de este repo. Una shell
abierta antes de la migración tenía el alias `hm-switch` viejo (→ `~/nixFlake`);
ejecutarlo reconstruyó la config legacy (modelo A, sin KillMode y con
`noctalia-sync`). Diagnóstico y reparación:

```bash
# 1. ¿La generación activa es legacy?
readlink -f ~/.config/systemd/user/noctalia-sync.path   # existe → sí
grep hm-switch ~/.bashrc                                 # ¿apunta a qué repo?

# 2. Parar el sync resucitado
systemctl --user stop noctalia-sync.path

# 3. Proteger las apps durante el switch de reparación
mkdir -p ~/.config/systemd/user/noctalia.service.d
printf '[Service]\nKillMode=process\n' \
  > ~/.config/systemd/user/noctalia.service.d/99-killmode-guard.conf
systemctl --user daemon-reload
systemctl --user show noctalia.service -p KillMode      # process

# 4. Reconstruir desde este repo (ruta explícita, sin alias)
home-manager switch --flake ~/nixFlake-tack#necro@$HOSTNAME

# 5. Limpiar el guardia (el unit del repo ya trae KillMode)
rm -rf ~/.config/systemd/user/noctalia.service.d
systemctl --user daemon-reload
```

Las shells abiertas conservan el alias viejo hasta reiniciarse: abrir una
terminal nueva o `source ~/.bashrc`. El `.bashrc` generado por este repo apunta
a `~/nixFlake-tack`.
