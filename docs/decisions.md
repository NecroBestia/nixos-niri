# Decisiones — migración a tack 2.0 + flake-parts híbrido

## D1 — Repo nuevo `~/nixFlake-tack`, repo viejo como fallback intacto

- **Decisión:** trabajar en un clon nuevo en `~/nixFlake-tack` (rama `tack-hybrid`, tag inicial `pre-tack`). `~/nixFlake` no se modifica y sigue siendo la fuente activa hasta el switch final.
- **Motivo:** Noctalia hardcodea `flakeDir` y su overlay de GUI escribe en el repo fuente; la migración exige un baseline estable y comparable. Un clon permite construir y comparar sin tocar la generación activa.
- **Consecuencia:** Los hardcodes de ruta se actualizan en T1.4 (`noctalia.nix`, `scripts.nix`, aliases de `shared/default.nix`). El repo viejo solo se usa para el clon y los diffs.

## D2 — Baseline de paridad al 2026-12-12

- Repo de trabajo: `~/nixFlake-tack`, commit `wip: estado actual antes de la migración a tack` + estado deepwork.
- Los cuatro outputs construyen desde el clon: desktop, notebook, HM desktop y HM notebook.
- Referencias guardadas en `/tmp/base-*`: out-links de los 4 builds, listas ordenadas de `home.file`, `home.file.source`, `home.packages` y `environment.systemPackages`, y generaciones actuales.
- Cualquier diferencia posterior se compara contra estas referencias.

## D3 — Paridad de `home.file` normaliza rutas de /nix/store (2026-12-12)

El plan pedía comparar las rutas `source` de `home.file` sin cambios, pero
cualquier edición del repo cambia el hash de `self.outPath` y, con él, todas
las rutas derivadas. La suite normaliza `/nix/store/<hash>-` a `STORE/` antes
de comparar: detecta cambios de nombre/versión o de archivo, no de hash.
Los cambios de contenido esperados en T1.4 (alias `nixFlake` → `nixFlake-tack`
en `.bashrc`, ruta embebida en `noctalia-sync`) se verificaron a mano y se
documentan en el ledger. Coste si el ruling es incorrecto: una regresión que
solo cambie el contenido de un archivo generado con el mismo nombre pasaría
la paridad automática.

## D4 — Pin dedicado para tack 2.0.0 (2026-12-12)

El plan asumía que `inputs.unstable` (rev `31ecbac`, oct-2026) traía tack
2.0.0; en realidad trae 1.0.1. Los pins de apps no pueden moverse sin romper
la paridad de la fase 1, así que se agregó un pin `tack` a
`github:manic-systems/tack?rev=9402a3b`, que empaqueta 2.0.0. El feature usa
`inputs.tack.packages`. La suite T1.3 ahora espera 21 pins (20 del plan + tack)
y T1.5 el pin dedicado. Coste si el ruling es incorrecto: un input extra
(21 en vez de 20) y builds de tack atados a su propio nixpkgs; si se prefiere
volver al plan, habría que aceptar tack 1.0.1 o mover `unstable`.

## D5 — Gate fase 1: paridad con una sola diferencia (2026-12-12)

T1.4 se revalida después de T1.5, por lo que `nix store diff-closures` contra
el baseline muestra únicamente `tack: ∅ → 2.0.0`; la suite T1.4 lo admite.
Los cuatro builds, `nix flake check`, las claves de `home.file` y las rutas
normalizadas de sources coinciden con el baseline. `tack look` reporta los 21
pins con narHash y sin cambios pendientes.

## D6 — Declarar `flake.homeManagerModules` (2026-12-12)

flake-parts conoce `flake.nixosModules` pero no `homeManagerModules`; con una
sola definición no se nota, pero al añadir la segunda feature (`niri`) el
módulo falla con "defined multiple times". Se declara la opción una vez en
`flake.nix` como `lazyAttrsOf raw` para que las features la mergeen. Coste si
el ruling es incorrecto: opción global nueva en el wiring (dos líneas).

## D3b — Paridad de sources por contenido (2026-12-12)

Mover un dotfile a `modules/features/<x>/config/` cambia la ruta `source`
aunque el contenido sea idéntico. El check definitivo compara, por cada clave
de `home.file`, el contenido del source base contra el actual, normalizando
hashes de `/nix/store/` y `nixFlake-tack` → `nixFlake`. Detecta cambios reales
de contenido; no penaliza mover archivos ni renombrar el repo.

## D7 — Revs congeladas; canales solo con aprobación (T3.4, 2026-12-12)

`tack dedup` no encontró nada que deduplicar y `tack look -v` reporta los 21
pins sin cambios; `all_follow` cubre `nixpkgs`, `nixpkgs-stable` y
`nixpkgs-unstable` y `kernel` mantiene `frozen = true`. Se decide **no**
reemplazar las URLs `?rev=` por canales o ramas en esta migración: la paridad
está validada contra revs exactas y cualquier canal introduce deriva de
versiones ajena al objetivo de "mismo comportamiento". Cambiar a canales queda
para una tarea posterior con aprobación explícita y `nix store diff-closures`
por pin.

Revisión 2026-12-13: `flake-parts` e `import-tree` eran los dos únicos pins sin
`?rev=` (seguían ramas y solo el lock los fijaba). Se anclaron a la rev que ya
tenían en el lock (`63bf28d`, `eb1b52e`), así los 21 pins son exactos y un
`tack update` masivo no puede mover tooling de build por sorpresa. En la misma
revisión se congelaron `unstable`, `opencode` y `dsh` (revertido en D15). Ver
D15 (2026-12-17): apps y skills pasan a rama sin freeze.

## D8 — Kernel 6.18.13 frozen con NVIDIA 570 (T3.4, 2026-12-12)

Verificación de compatibilidad: las series propietarias 570/575/580 son las
últimas que soportan kernels hasta la línea 6.18 (LTS); el salto a 6.19+
requiere 580.126.18 o superior. El pin `kernel` (6.18.13) con NVIDIA
570.195.03 se mantiene `frozen = true`; moverlo rompería el driver de la GTX
970 (Maxwell) y no hay fix de USB del notebook que justifique el riesgo sin
prueba en hardware. Cualquier actualización futura debe mover kernel y driver
juntos y validarse con `nvidia-smi` en el desktop.

Nota (D15, 2026-12-17): el flag `frozen` se quitó de todos los pins, incluido
`kernel`, pero el pin conserva su `?rev=` exacta en 6.18.13 y `tack update`
sigue reportándolo `unchanged`; no se mueve sin editar la rev.

## D9 — Limpieza de configs muertas (T3.4, 2026-12-12)

Se eliminaron `home-manager/modules/obs.nix` (no importado; OBS está muerto
como paquete), `home-manager/config/neovim` (reemplazado por
`modules/features/nvim/config/nvim` desde T2.4), `home-manager/config/waybar`
(sin módulo que lo cablee) y `home-manager/config/dsh/*.mjs` (el parche
"Always allow" es nativo desde dsh 0.2.2 y sus anclajes ya no existen). Antes
de borrar se verificó por grep que ninguna referencia de configuración los
usara; los comentarios históricos en módulos no cuentan como wiring.

## D10 — Evaluación Noctalia (T3.5): recomendación B + E′ (2026-12-12)

La matriz completa (plantillas activas, outputs, hooks, dueño HM y clases a–d)
está en `docs/noctalia-apps.md`. Hallazgos que condicionan la decisión:

- `noctalia-sync` escribe el TOML del repo desde activation y systemd, con
  `flakeDir`/`storeRoot` hardcodeados y merge add-only que nunca borra claves;
  el prototipo confirmó que una clave eliminada en la GUI queda en el repo.
- La activation fuerza `config.toml` y 8 `.kdl` de niri a copias escribibles,
  aunque solo `noctalia.kdl` es generado.
- `sioyek/apply.sh` intenta añadir `source` a un `home.file` read-only (falla y
  el tema no se carga); `kitty/apply.sh` reescribiría `kitty.conf` (HM) si su
  contenido cambiara; gtk deja `gtk.css` fuera de HM; opencode/obsidian/
  community-neovim/starship son outputs muertos o rotos; papirus pisa el icon
  theme de HM.
- `noctalia config export merged` funciona headless (sin flag `--credentials`,
  que ya no existe); el diff semántico es viable como comando de solo lectura.

Modelo de sync recomendado para el gate (pendiente de aprobación): **B (promoción manual con
`noctalia-capture` read-only) + E′ (TOML único con include por host) +
aislamiento de artefactos**. C queda como alternativa si se prioriza no perder
ajustes aunque no se promuevan; A se documenta como riesgo y no se recomienda.
**Pendiente: aprobación explícita del usuario para implementar T3.6.**

## D11 — Modelo de sync elegido: B + E′ (T3.6, 2026-12-12)

El usuario aprobó **B + E′** en el gate de T3.5. Implementación: config curada
read-only (`common.toml` + `hosts/<host>.toml` con `[include] autoload=false`),
`noctalia-capture` de solo lectura, sin `noctalia-sync`/`flakeDir`/`storeRoot`
ni units que escriban el repo. Artefactos aislados: niri solo `noctalia.kdl`
generado (bootstrap vacío si falta), gtk.css en HM con `@import`, sioyek
declara su `source`, un único generador de nvim; plantillas muertas deshabilitadas.
El split common/host se validó round-trip contra los TOML originales y
`noctalia config validate` pasa en ambos hosts.

## D12 — README y cierre de fase 3 (T3.7, 2026-12-12)

README reescrito para la estructura tack/híbrida (wiring, `/`features,
comandos tack, kernel frozen, modelo Noctalia B+E′, fallback al repo viejo).
El inventario quedó actualizado a las rutas de features y la fase 3 cierra con
el tag `fase-3`.

## D13 — KillMode=process en noctalia.service (2026-12-12)

Síntoma: al hacer `hm-switch` o cambiar algo en Noctalia se cerraban Firefox,
apps Electron y Nautilus. Causa: las apps lanzadas desde el launcher/dock de
Noctalia heredan el cgroup de `noctalia.service`; con el `KillMode=control-group`
por defecto, systemd mata todo el cgroup al reiniciar la unidad (y HM la
reinicia en cada switch o cambio de config). Se fija `KillMode=process`: la
señal va solo al proceso principal y las apps sobreviven. Verificado moviendo un
proceso canario al cgroup y reiniciando la unidad: sobrevive.

## D14 — Drill de rollback T5.5 no ejecutado (2026-12-13)

El usuario decidió saltar el reinicio en la generación anterior. El camino de
rollback queda documentado en `docs/testing.md` (`nixos-rebuild switch
--rollback`, `home-manager generations`/`--switch-generation`, fallback a
`~/nixFlake`), y las generaciones viejas siguen en GRUB. Coste si el ruling es
incorrecto: el primer rollback real no está ensayado; el fallback por repo
viejo y las generaciones existentes cubren el caso.

## D15 — Apps y skills siguen su rama, sin freeze (2026-12-17)

A pedido del usuario, los pins de `apps` (`unstable`, `opencode`, `dsh`,
`tack`) y los 10 de `skills` dejan de llevar `?rev=` en `.tack/pins.toml` y
usan la URL de rama por defecto de su repo. Se quitaron todos los `frozen = true`
(incluido `kernel`, que queda con `frozen = false` pero sigue protegido por su
`?rev=` 6.18.13, ver D8). `tack update apps`, `tack update skills` o
`tack update <pin>` resuelven la última rev y la escriben en
`pins.lock.json` con `narHash`; el lock mantiene el build reproducible entre
updates y `tack look -v` muestra el drift.

`unstable`, `opencode` y `dsh` apuntan los tres a `github:NixOS/nixpkgs`, así
que siguen master y resuelven a la misma rev (ec9b0bc al momento de este
cambio); `tack` sigue `github:manic-systems/tack` (c1b7548). Los 6 pins de
`system` conservan `?rev=` exacta. Revisa D7 para apps/skills. Ver D16: los
tres pins de nixpkgs pasan a la rama `nixpkgs-unstable` para evitar builds.

## D16 — Pins de nixpkgs a `nixpkgs-unstable` para evitar builds (2026-12-17)

`unstable`, `opencode` y `dsh` apuntaban a `github:NixOS/nixpkgs` (master). Un
`tack update` los movió a un commit master sin caché binaria y `hm-switch`
quería compilar 43 derivaciones: cadena .NET/ASP.NET SDK de osu-lazer,
llama-cpp/whisper/ffmpeg-full de kdenlive, firefox/librewolf con onnxruntime.
Se cambian los tres a `github:NixOS/nixpkgs/nixpkgs-unstable`, rama que Hydra
construye y sube a cache.nixos.org.

Verificación con `nix build --dry-run` en `1e69be9`: HM desktop baja a 10
derivaciones livianas (wrappers de firefox/kdenlive/osu + generation) y 29
paths desde caché (542.9 MiB); notebook 11 derivaciones. En el
`nixosConfiguration` las 169 derivaciones restantes son casi todas
`tack-2.0.0` y crates Rust por el pin `tack` siguiendo master (`c1b7548`), más
unidades de sistema; niri y opensnitch sí salen de caché. Si se quiere evitar
también ese build de tack en `sys-switch`, fijar `tack` a una rev ya construida
(`?rev=9402a3b...`).

## D17 — Noctalia sigue `main` (2026-12-17)

A pedido del usuario, el pin `noctalia` deja de estar fijado a `?rev=` y usa
`github:noctalia-dev/noctalia` (rama main). `tack update noctalia` lo movió de
`8682987` (v5.4.0) a `0018fbb` (v5.8.0); el lock resolvió rev/narHash nuevos y
conserva `follows = { nixpkgs = "nixpkgs-noctalia"; }` (ese pin sigue con
`?rev=` exacta). Evaluación HM desktop/notebook OK, `noctalia config validate`
con v5.8.0 da "Config is valid", y el dry-run de HM desktop quiere construir
`noctalia-5.8.0` (el flake externo no está en cache.nixos.org: cada rev nueva
se compila localmente; el build de la generación HM fue OK). Quedan 6 pins
con `?rev=`
exacta: `nixpkgs`, `nixpkgs-noctalia`, `home-manager`, `flake-parts`,
`import-tree` y `kernel`; 15 en rama (`noctalia`, `apps` y `skills`).

## D18 — Papirus Icons re-habilitado y Obsidian con gnome-libsecret (2026-12-24)

- **Carpetas de Nautilus:** `papirus-icons` quedó fuera de `community_ids` en
  T3.6; los symlinks locales de `~/.local/share/icons` conservaban el último
  color aplicado (13-dic, `black`) y no seguían la paleta. Se re-habilita en
  `hosts/desktop.toml` y `hosts/notebook.toml`. `apply.sh` fija `icon-theme`
  por gsettings (Papirus-Dark/Light según el surface) y `papirus-folders`
  recolorea los tamaños 22–64; se acepta el override de runtime sobre el
  `iconTheme` de HM. Validado tras `hm-switch` desktop: `colors-final`
  (24-dic, `#917257` → `brown`) y `folder.svg -> folder-brown.svg`.
- **Obsidian / keyring:** con `XDG_CURRENT_DESKTOP=niri`, Electron elige
  `--password-store=basic` (`safeStorage.isEncryptionAvailable() == false`) y
  Obsidian muestra "Encryption not available". `gnome-keyring` sí está activo
  y `org.freedesktop.secrets` responde. Se envuelve Obsidian con
  `override { commandLineArgs = "--password-store=gnome-libsecret"; }`
  (módulo obsidian), lo que da backend `gnome_libsecret` y
  `isEncryptionAvailable() == true` con el mismo Electron. Requiere
  reiniciar Obsidian para que el proceso tome el flag.

## D19 — tack desde nixpkgs-unstable y nixpkgs del sistema a 26.11 (2026-12-26)

- **tack sin pin propio:** la feature `tack` usa
  `inputs.unstable.legacyPackages.${system}.tack` en lugar de un input `tack`
  dedicado. El pin `github:manic-systems/tack` seguía master y su derivación
  no estaba en caché (compilaba Rust/crates en cada update); el de
  `nixpkgs-unstable` es `tack-2.0.0` cacheado (`xq9jq4…`, descarga de 2.6 MiB).
  Se elimina `[inputs.tack]`; quedan 18 pins (el worktree ya había quitado
  `tutiendaweb-public`).
- **nixpkgs 26.11:** `nixpkgs` pasa a `github:NixOS/nixpkgs/nixos-26.11`
  (`a70507a`, versión 26.11.20261223) y `home-manager` a
  `github:nix-community/home-manager/release-26.11` (`9119e11`) para
  acompañarlo. `nixpkgs-noctalia` ya estaba en 26.11.20261023 (`3ec6363`) y no
  se toca; `stateVersion` no cambia.
- **Kernel 6.18.70 en vez del pin 6.18.13:** conservar `inputs.kernel`
  (6.18.13 de 26.05) con NixOS 26.11 falló primero por atributos que el nuevo
  módulo espera (`buildDTBs`/`target`) y luego al construir
  `linux-zen-6.18.13-modules` (`cp: cannot stat modules.cer`). Se elimina el
  pin `[inputs.kernel]` y ambos hosts usan `boot.kernelPackages =
  pkgs.linuxPackages_6_18` (6.18.70, LTS de 26.11), misma línea 6.18 que
  soporta NVIDIA 570 (D8).
- **initrd:** NixOS 26.11 eliminó el initrd scripted y la opción
  `boot.initrd.systemd.enable` ya no tiene efecto; se quita de
  `modules/features/bootloader/_impl/system.nix` (systemd es el único initrd).
