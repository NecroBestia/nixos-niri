#!/usr/bin/env python3
"""noctalia-capture — diff de solo lectura entre la config curada y el merged.

Modelo B (T3.5): la GUI escribe ~/.local/state/noctalia/settings.toml; este
comando exporta `noctalia config export merged` y lo compara, clave por clave,
contra la config curada por Nix (common.toml + host.toml). No escribe nada:
solo imprime qué agregó, cambió o quitó el overlay para que el usuario decida
qué promover al repo y commitear.

Uso:
  noctalia-capture            # diff legible
  noctalia-capture --raw      # solo la ruta del merged exportado
"""
from __future__ import annotations

import argparse
import subprocess
import sys
import tomllib


def leaves(obj, prefix=()):
    if isinstance(obj, dict):
        for k, v in obj.items():
            yield from leaves(v, prefix + (str(k),))
    else:
        yield prefix, obj


def load(path: str) -> dict:
    with open(path, "rb") as f:
        data = tomllib.load(f)
    data.pop("include", None)
    return dict(leaves(data))


def norm(v):
    if isinstance(v, float):
        return round(v, 6)
    if isinstance(v, list):
        return [norm(x) for x in v]
    return v


def fmt(path) -> str:
    return ".".join(path)


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--base", required=True)
    ap.add_argument("--host", required=True)
    ap.add_argument("--raw", action="store_true")
    args = ap.parse_args()

    exported = subprocess.run(
        ["noctalia", "config", "export", "merged"],
        check=True, capture_output=True, text=True,
    ).stdout
    merged = {k: norm(v) for k, v in dict(leaves(tomllib.loads(exported))).items()}
    curated = load(args.base)
    curated.update(load(args.host))
    curated = {k: norm(v) for k, v in curated.items()}

    if args.raw:
        print(exported, end="")
        return 0

    added = sorted(set(merged) - set(curated))
    removed = sorted(set(curated) - set(merged))
    changed = sorted(k for k in set(merged) & set(curated) if merged[k] != curated[k])

    print(f"# overlay agrega: {len(added)}")
    for k in added:
        print(f"+ {fmt(k)} = {merged[k]}")
    print(f"# overlay cambia: {len(changed)}")
    for k in changed:
        print(f"~ {fmt(k)}: {curated[k]} -> {merged[k]}")
    print(f"# curado y ausente del merged: {len(removed)}")
    for k in removed:
        print(f"- {fmt(k)} = {curated[k]}")
    print("\n# Promové a mano lo que quieras conservar (common.toml u hosts/*.toml)")
    print("# y commiteá el repo. Este comando nunca escribe.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
