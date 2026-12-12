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
