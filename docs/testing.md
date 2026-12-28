# Testing y operación (T5)

## Suite del plan

```bash
./tests/plan-check.sh --list            # tareas disponibles
./tests/plan-check.sh --only T3         # prefijo (T3.1..T3.7)
./tests/plan-check.sh --fast            # sin builds/paridad (iteración)
./tests/plan-check.sh                   # completa: builds + paridad
./tests/plan-check.sh --full            # + clon limpio y offline (T5.2)
./tests/plan-check.sh --runtime         # + smoke T5.3/T5.4 (host real)
./tests/plan-check.sh --baseline        # regenera /tmp/base-* desde tag pre-tack
```

El baseline (`/tmp/base-*`) se genera desde el tag `pre-tack` en un worktree
temporal. La paridad ignora únicamente los deltas documentados: pin tack,
Noctalia B+E′ (gtk.css, host.toml, noctalia.kdl, sync→capture y sus deps) y el
renombre `nixFlake` → `nixFlake-tack` en contenido de dotfiles.

## Matriz eval/build (T5.1)

```bash
nix flake check
nix build .#nixosConfigurations.desktop.config.system.build.toplevel --out-link /tmp/f5-desktop
nix build .#nixosConfigurations.notebook.config.system.build.toplevel --out-link /tmp/f5-notebook
nix build .#homeConfigurations."necro@desktop".activationPackage --out-link /tmp/f5-hm
nix build .#homeConfigurations."necro@notebook".activationPackage --out-link /tmp/f5-hm-nb
nix store diff-closures /tmp/base-desktop /tmp/f5-desktop
nix store diff-closures /tmp/base-hm-desktop /tmp/f5-hm
```

## Clon limpio y offline (T5.2)

`./tests/plan-check.sh --full --only T5.2`. Clona el repo en
`/tmp/nixflake-clean-check`, corre `nix flake check`, los 4 builds y repite
desktop/HM con `--offline`. Un fallo offline indica un pin sin `narHash` o una
dependencia del working tree (staging incompleto).

## Smoke runtime (T5.3 desktop / T5.4 notebook)

Requiere aplicar la generación real; no lo corre la suite sin `--runtime`.

1. `git -C ~/nixFlake-tack status --porcelain` debe estar vacío.
2. `sudo nixos-rebuild boot --flake ~/nixFlake-tack#desktop && sudo reboot`
   (notebook: `#notebook`).
3. Tras el login: `hm-switch` (Home Manager) y verificar:
   - niri arranca; `~/.config/niri/noctalia.kdl` existe (lo genera Noctalia).
   - barra/launcher/ajustes de Noctalia; `noctalia config validate`.
   - audio (`wpctl status`; `pactl` si existe), bluetooth, red, montajes.
   - `nvidia-smi` (desktop) y `uname -r` = 6.18.x (6.18.70, `linuxPackages_6_18`).
   - steam, kitty, nvim, firefox, zathura/sioyek (tema cargado).
   - `opencode` TUI: 14 skills y 10 plugins; `dsh` arranca.
   - Cambiar wallpaper desde Noctalia y comprobar:
     `git -C ~/nixFlake-tack status --porcelain` sigue vacío;
     `noctalia-capture` muestra solo el diff del overlay, sin escribir.
   - Limpiar del overlay las listas viejas de plantillas
     (`~/.local/state/noctalia/settings.toml`) si `noctalia-capture` las
     reporta; validar de nuevo.
4. `./tests/plan-check.sh --runtime --only T5.3` en desktop (o T5.4 en notebook).

## Rollback (T5.5)

```bash
# Sistema: volver a la generación anterior (el bootloader conserva las entradas)
sudo nixos-rebuild switch --rollback
# o elegir otra generación en el menú de systemd-boot/GRUB
sudo /run/current-system/bin/switch-to-configuration boot  # tras cambiar generation

# Home Manager: listar y volver a una generación previa
home-manager generations
home-manager switch --switch-generation <N>

# Fallback total: el repo viejo sigue en main
sudo nixos-rebuild switch --flake ~/nixFlake#desktop
```

Verificar tras el rollback: `nvidia-smi`, audio, red y que
`git -C ~/nixFlake-tack status` siga limpio (el rollback no toca el repo).

## Drills de tack (T5.6)

En un clon desechable para no mover los pins del repo:

```bash
git clone ~/nixFlake-tack /tmp/tack-drill && cd /tmp/tack-drill
tack look                      # 18 pins: nixpkgs 26.11, HM release-26.11; resto en rama/lock
tack update apps               # mueve el grupo apps a la última rev de su rama
tack undo                      # revierte al estado anterior
tack freeze <pin>              # opcional: congela un pin (escribe frozen="<rev>")
tack look -v                   # confirma revs y follows
git diff -- .tack              # solo debe quedar lo que decidas commitear
```

En el repo real, `git diff -- .tack` debe quedar vacío: los pins solo cambian
con un `tack update` explícito y su commit correspondiente.

Notas medidas en el drill (2026-12-12):

- `tack update nixpkgs` sobre una URL con `?rev=` exacta reporta `unchanged`:
  mover revs requiere cambiar la URL a un canal/rama (decisión D7) o editar el
  pin; no hay deriva automática. Los grupos `apps` y `skills` (rama, sin freeze,
  D15) se mueven con `tack update apps`/`tack update skills` o nombrando el pin.
- `tack freeze <pin>` reescribe el pin como `frozen = "<rev>"` (no `true`).
  El repo no usa `frozen = true`; no ejecutar `tack freeze` sobre el repo.
