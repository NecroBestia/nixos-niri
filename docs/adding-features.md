# Añadir un pin y una aplicación

Guía práctica para este repo: cómo funciona `tack`, cómo se compone una feature
(patrón dendrítico) y los pasos para añadir un paquete o un flake externo.

## tack en 30 segundos

```
.tack/
├── pins.toml       # declaración: url/rev, grupo, follows, frozen
├── pins.lock.json  # lock generado: rev + narHash + metadata
└── default.nix     # import ./.tack { } → attrset de inputs
```

`flake.nix` solo cablea:

```nix
pins = import ./.tack { };
inputs = pins // { inherit self; };
pins.flake-parts.lib.mkFlake { inherit inputs self; } { ... }
```

`flake.lock` queda vacío: los inputs viven en `.tack/`. Nunca uses
`nix flake update`; se usan los comandos de tack.

### Pins

```toml
[inputs.miApp]
url = "github:owner/miApp?rev=<sha>"
group = "apps"
```

- `rev` exacta = reproducible. `tack update miApp` sobre `?rev=` reporta
  `unchanged`: para moverlo hay que cambiar la URL a un canal/rama o editar la
  rev. En este repo ningún pin usa `?rev=` exacta; `nixpkgs`,
  `home-manager` y `noctalia` siguen ramas y el resto resuelve en el lock
  (D19).
- `group` permite `tack update apps` (grupos del repo: `system`, `apps`,
  `hardware`, `skills`).
- `follows = { nixpkgs = "nixpkgs"; }` evita duplicar nixpkgs.
- `[all_follow]` aplica a todos los pins con ese nombre de input.
- Sin `?rev=` el pin sigue la rama por defecto de su URL; `tack update <pin>` o
  `tack update <grupo>` resuelve la última rev y la escribe en el lock. El pin
  `noctalia`, los 3 de `apps`, `nixpkgs`, `home-manager` y los 9 de `skills`
  funcionan así, sin `frozen`.
- `frozen = true` impediría que un `tack update` masivo mueva el pin; este repo
  no congela ninguno (`frozen = false` explícito o ausente).

```bash
tack add miApp github:owner/miApp?rev=<sha>
tack update miApp
tack look -v
tack tree miApp
tack undo
tack dedup
tack freeze <pin> / tack unfreeze <pin>
```

Commitear siempre `pins.toml` + `pins.lock.json` juntos.

### Actualización de pins (ramas y revs)

- **Ramas (noctalia, apps y skills, 13 pins):** la URL no lleva `?rev=`
  (`github:owner/repo`). `tack update noctalia|apps|skills` o
  `tack update <pin>` consultan la rama, resuelven la última rev y la escriben
  en `pins.lock.json` junto con `narHash`/`lastModified`. `tack look -v` muestra
  el drift sin escribir. No hay freeze: los pins no están congelados.
- **Ramas de canal (`nixpkgs` → `nixos-26.11`, `home-manager` →
  `release-26.11`):** se mueven igual con `tack update nixpkgs home-manager`
  (D19). `nixpkgs-noctalia`, `flake-parts` e `import-tree` usan URL `?...` con
  la rev fijada en el lock.

El lock siempre guarda la rev exacta + `narHash`: Nix construye reproducible
aunque la URL apunte a una rama. Commit de `pins.toml` + `pins.lock.json` con
cada cambio.

`tack update` sobre pins en rama consulta la API de GitHub (`commits/HEAD`); el
límite anónimo es 60/h y al agotarse devuelve `auth: ...`. El alias `tack` del
shell inyecta `GH_TOKEN=$(gh auth token)`; fuera del shell usar
`GH_TOKEN=$(gh auth token) tack update` (o exportar `GH_TOKEN`/`GITHUB_TOKEN`).

`unstable`, `opencode` y `dsh` apuntan los tres a
`github:NixOS/nixpkgs/nixpkgs-unstable` (rama de canal que Hydra construye y
sube a caché): al seguir la rama, resuelven a la misma rev y se mueven juntos
con `tack update apps`. No usar `github:NixOS/nixpkgs` a secas (master): sus
commits no tienen caché binaria garantizada y `hm-switch` compila desde fuente
(dotnet/ASP.NET, llama-cpp, firefox, onnxruntime…). `opencode`/`dsh` no son
repos propios, son snapshots de nixpkgs para tener versiones más nuevas de esos
paquetes; las ~20 apps de `unstable` comparten ese snapshot. `tack` no tiene
pin propio: la feature usa `inputs.unstable.legacyPackages.<sys>.tack`
(cacheado, D19). `noctalia` sigue
`github:noctalia-dev/noctalia` (main) con su input `nixpkgs` siguiendo al pin
`nixpkgs-noctalia`; cada rev nueva del flake de Noctalia se
construye localmente (no está en cache.nixos.org).

## Patrón dendrítico

```
flake.nix                          # wiring
└── import-tree ./modules/features
    └── features/<x>/default.nix   # declara flake.nixosModules.<x> / flake.homeManagerModules.<x>
        ├── _impl/                 # módulo real, helpers, scripts
        └── config/                # dotfiles
modules/hosts/desktop.nix          # elige qué features usa el host
modules/hosts/notebook.nix
modules/hosts/home.nix
```

Reglas:

- `import-tree` solo importa `default.nix` bajo `modules/features/`.
- **Solo** esos `default.nix` declaran `flake.*`; lo demás va en `_impl/` o con
  prefijo `_`.
- El host compone: `self.nixosModules.<x>` en desktop/notebook,
  `self.homeManagerModules.<x>` en `home.nix`.
- Cada feature es dueña de su paquete, configs y módulos.

## Receta A — app que ya está en nixpkgs

```bash
mkdir -p modules/features/miApp/_impl
cat > modules/features/miApp/default.nix <<'EOF'
{ ... }:
{
  flake.homeManagerModules.miApp = import ./_impl/home.nix;
}
EOF
cat > modules/features/miApp/_impl/home.nix <<'EOF'
{ pkgs, ... }:
{
  home.packages = [ pkgs.miApp ];   # o pkgs-unstable.miApp
}
EOF
```

Añadir `self.homeManagerModules.miApp` en `modules/hosts/home.nix` (o en
desktop/notebook si es módulo de sistema).

## Receta B — app de un flake externo

1. Pin y lock:

```bash
tack add miApp github:owner/miApp?rev=<sha>
# editar pins.toml si hace falta: group = "apps", follows = { nixpkgs = "nixpkgs"; }
tack update miApp
tack look -v
```

2. Feature:

```nix
# modules/features/miApp/default.nix
{ ... }:
{
  flake.homeManagerModules.miApp = import ./_impl/home.nix;
}
```

```nix
# modules/features/miApp/_impl/home.nix
{ pkgs, inputs, ... }:
{
  home.packages = [
    inputs.miApp.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
}
```

3. Manifest en `modules/hosts/home.nix`:

```nix
self.homeManagerModules.miApp
```

4. Verificar y aplicar:

```bash
git add -A
nix build .#homeConfigurations."necro@desktop".activationPackage
hm-switch
```

Para un **módulo de sistema** (servicio, hardware), el `default.nix` declara
`flake.nixosModules.miApp` y el módulo va en `_impl/system.nix`; se agrega a
`modules/hosts/desktop.nix` / `notebook.nix`.

## Gotchas

- `git add -A` antes de `nix build`/`eval`: los flakes ignoran archivos sin
  trackear.
- No usar `nix flake update`; usar `tack update`.
- `tack freeze` escribe `frozen = "<rev>"`, no `true`; el repo usa `true`.
- Si el flake externo trae su propio nixpkgs, usar `follows`/`all_follow`.
- Un pin nuevo puede compilar desde fuente la primera vez si su caché no está
  configurada; después queda en el store.
- Commitear pin + lock + feature en el mismo cambio.

Ejemplo real: `inputs.opencode` en `.tack/pins.toml` (`group = "apps"`) lo
consume `modules/features/opencode/_impl/home.nix`.
