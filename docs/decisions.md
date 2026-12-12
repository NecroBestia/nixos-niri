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
