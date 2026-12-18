# nixFlake-tack — NixOS + Home Manager sobre tack 2.0 y flake-parts

Configuración declarativa de dos máquinas (desktop y notebook) con Niri como
compositor Wayland. La estructura es híbrida: `flake.nix` solo cablea tack,
flake-parts e import-tree; cada capacidad vive en una **feature** auto-importada.

| Host | Descripción |
|---|---|
| **desktop** | PC sobremesa, NVIDIA 570 (GTX 970), dual-boot, kernel 6.18.13 pineado |
| **notebook** | ThinkPad, batería/thermal, USB fix del kernel pineado |

## Estructura

```
nixFlake-tack/
├── flake.nix                  # wiring: tack + flake-parts + import-tree
├── flake.lock                 # vacío a propósito: los inputs viven en .tack/
├── .tack/
│   ├── pins.toml              # 21 pins: 6 con rev exacta (5 system+kernel); 15 en rama (noctalia/apps/skills)
│   ├── pins.lock.json         # narHash resueltos
│   └── default.nix            # (import ./.tack) { } → inputs
├── modules/
│   ├── hosts/                 # manifests: qué features usa cada host
│   │   ├── desktop.nix        # nixosConfigurations.desktop
│   │   ├── notebook.nix       # nixosConfigurations.notebook
│   │   └── home.nix           # homeConfigurations."necro@<host>"
│   └── features/<name>/
│       ├── default.nix        # SOLO aquí se declara flake.*Modules
│       ├── _impl/             # módulos/helpers (no los ve import-tree)
│       └── config/            # dotfiles y scripts
├── nixos/                     # configuración cruda del sistema (hosts + shared)
├── home-manager/              # configuración cruda de usuario (hosts + shared)
├── docs/                      # inventory, decisions, noctalia-apps, testing
└── tests/plan-check.sh        # suite de aceptación del plan de migración
```

`import-tree ./modules/features` importa únicamente los `default.nix` de cada
feature. Regla: **solo** esos archivos declaran `flake.nixosModules.<x>` o
`flake.homeManagerModules.<x>`; todo lo demás va bajo `_impl/` o con prefijo
`_`. Añadir una feature = crear `modules/features/<x>/default.nix` y sumar
`self.nixosModules.<x>` / `self.homeManagerModules.<x>` al host que corresponda.

## Comandos

```bash
# Rebuild (alias declarados en home-manager/shared)
hm-switch     # home-manager switch --flake ~/nixFlake-tack#"necro@$HOSTNAME"
sys-switch    # sudo nixos-rebuild switch --flake ~/nixFlake-tack#$HOSTNAME

# Pins (tack 2.0, instalado por la feature tack)
tack look                  # estado de los 21 pins
tack update system         # mueve system (noctalia en rama; el resto rev exacta: unchanged)
tack update noctalia       # mueve solo Noctalia a la última main
tack update apps           # mueve apps (rama) a la última rev de su repo
tack update skills         # mueve skills (rama) a la última rev de su repo
tack update nixos-skill    # mueve un pin individual
tack undo                  # revierte el último update con historial
tack dedup                 # deduplica follows
tack freeze <pin>          # opcional: congela un pin en su rev lockeada

# Verificación
nix flake check
./tests/plan-check.sh --list          # tareas del plan
./tests/plan-check.sh --only T3       # prefijo de tarea
./tests/plan-check.sh                 # suite completa (builds + paridad)
```

- **Kernel fijado por rev:** `inputs.kernel` está en 6.18.13 con `?rev=` exacta
  (D8); NVIDIA 570 (Maxwell) solo soporta hasta la línea 6.18. No mover kernel
  y driver por separado; validar con `nvidia-smi` en desktop.
- **Nunca `nix flake update`:** los inputs se gestionan con tack. `flake.lock`
  queda vacío porque tack inyecta los pins en evaluación.
- **Staging:** `git add -A` antes de cualquier `nix build`/`eval` (los flakes
  ignoran archivos sin trackear).

## Noctalia (modelo B + E′)

- Config curada read-only: `common.toml` + `hosts/<host>.toml`, este último
  incluye al común y gana (`[include] autoload=false`).
- La GUI escribe solo `~/.local/state/noctalia/settings.toml` (overlay de
  runtime, gana sobre lo curado).
- `noctalia-capture` (solo lectura) muestra el diff overlay ↔ curado para
  promover a mano y commitear. No existe ningún servicio que escriba el repo.
- Las plantillas generan únicamente artefactos dedicados (`noctalia.conf`,
  `noctaliarc`, `noctalia.css`, `noctalia.kdl`, `noctalia.lua`); los configs
  base de HM son read-only y declaran el include/source.
- Matriz completa y política por app: `docs/noctalia-apps.md`.

## Documentación

- `docs/inventory.md` — 218 filas de paquetes con attr, host, origen y fase.
- `docs/decisions.md` — decisiones D1–D14 y rulings de la migración.
- `docs/adding-features.md` — tack, patrón dendrítico y recetas para añadir pin/app.
- `docs/noctalia-apps.md` — plantillas, hooks, outputs y modelo de sync.
- `tests/README.md` — cómo correr la suite, modos `--fast/--full/--runtime` y baseline.

## Fallback

El repo anterior `~/nixFlake` quedó intacto en `main` durante la migración; se
puede volver a él con `sudo nixos-rebuild switch --flake ~/nixFlake#<host>` si
una generación nueva falla. El tag `pre-tack` de este repo marca el baseline.

**Gotcha (2026-12-13):** `hm-switch`/`sys-switch` son alias definidos en el
`.bashrc` que gestiona Home Manager. Una shell abierta **antes** de la
migración conserva en memoria el alias viejo (apuntando a `~/nixFlake`) y, al
ejecutarlo, reconstruye la generación legacy: sin `KillMode=process` y con
`noctalia-sync`, lo que mata las apps lanzadas desde el launcher en el restart.
Después de migrar, abrir una shell nueva o `source ~/.bashrc`; ante la duda usar
la ruta explícita:
`home-manager switch --flake ~/nixFlake-tack#necro@$HOSTNAME`.

## Problemas conocidos (known issues)

- `settings.toml` de Noctalia puede conservar claves/plantillas viejas y ganar
  sobre la config curada; `noctalia-capture` las muestra. Limpiarlas tras el
  primer switch (T5.3).
- Los 6 pins con `?rev=` exacta (`nixpkgs`, `nixpkgs-noctalia`, `home-manager`,
  `flake-parts`, `import-tree` y `kernel`) reportan `unchanged`; mover revs
  exige editar el pin (D7). Los 15 en rama (`noctalia`, los 4 de `apps` y los
  10 de `skills`) siguen la rama por defecto de su repo sin freeze: `tack
  update system|apps|skills` (o `<pin>` nombrado) los mueven a la última rev
  (D15, D17). `unstable`, `opencode` y `dsh` apuntan los tres a
  `github:NixOS/nixpkgs/nixpkgs-unstable` (rama de canal construida por Hydra,
  cacheada) y resuelven a la misma rev (D16). `noctalia` sigue
  `github:noctalia-dev/noctalia` y su `nixpkgs` sigue `nixpkgs-noctalia` (rev
  exacta).
- `tack freeze` escribe `frozen = "<rev>"`; el repo no usa `frozen = true`.
- `tack update` de pins en rama consulta la API de GitHub; sin token el límite
  anónimo (60/h) devuelve 403. El alias `tack` del shell inyecta
  `GH_TOKEN=$(gh auth token)`; fuera del shell:
  `GH_TOKEN=$(gh auth token) tack update`.
- Los user templates de Noctalia no expanden `$XDG_CONFIG_HOME`: el output de
  nvim usa path absoluto `/home/necro/...` (igual en ambos hosts).
- Las apps lanzadas desde Noctalia viven en su cgroup; el módulo fija
  `KillMode=process` para que un restart de la unidad no las cierre (D13).
- El drill de rollback (T5.5) no se ejecutó (decisión D14); el procedimiento
  está en docs/testing.md.
- El smoke runtime (T5.3/T5.4) requiere aplicar la generación en el hardware
  real; no lo cubre la suite por defecto.
