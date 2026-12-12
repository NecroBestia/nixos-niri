# Suite de aceptación (`tests/plan-check.sh`)

Traduce a checks ejecutables los criterios de cada tarea del plan
`2026-12-11-tack-hibrido-nixos.md`. Es la definición de "punto pasado": si un
check de la tarea falla, la tarea no está completa.

## Uso

```bash
./tests/plan-check.sh --list              # lista IDs de tareas
./tests/plan-check.sh                     # estático + eval + builds/paridad
./tests/plan-check.sh --fast              # solo estático/eval (iteración)
./tests/plan-check.sh --only T1.4         # una tarea
./tests/plan-check.sh --only T2 --fast    # una fase
./tests/plan-check.sh --full              # incluye T5.2 (clon limpio + builds offline)
./tests/plan-check.sh --runtime           # incluye smoke runtime T5.3/T5.4
./tests/plan-check.sh --baseline          # (re)genera /tmp/base-* desde el tag pre-tack
```

Salida TAP-like: `ok N - TAREA: detalle`, `not ok N - ...`, y
`ok ... # SKIP ...` para checks que requieren flags o el host correcto. El
exit code es 0 solo si `fail: 0`.

## Capas

- **Estático/eval**: archivos, greps, wiring de manifiestos, evaluaciones Nix
  puntuales. Siempre corre.
- **Builds/paridad**: `nix build` de los 4 outputs y `nix store diff-closures` +
  diffs de `home.file`/paquetes contra el baseline `/tmp/base-*`. Se omite con
  `--fast`.
- **Runtime**: smoke tests sobre el sistema ya cambiado (T5.3/T5.4). Solo con
  `--runtime`.
- **Clon limpio**: T5.2, solo con `--full`.

## Baseline

`/tmp/base-*` se genera desde el commit etiquetado `pre-tack` (estado previo a
la migración). Regenerarlo con `./tests/plan-check.sh --baseline`; usa un
worktree en `/tmp/nixflake-pre-tack`.

## Reglas

- Antes de correr checks con builds: `git add -A` (Nix no ve archivos no
  trackeados en un flake git).
- Los checks de paridad permiten únicamente la adición de `tack` en los
  closures (fase 1 en adelante); cualquier cambio de versión falla.
- Los checks de "árbol git limpio" se aplican en los gates de fase (T1.6,
  T2.10, T4.4, T6.3).
