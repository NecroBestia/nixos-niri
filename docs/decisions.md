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
