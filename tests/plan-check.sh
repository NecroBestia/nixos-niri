#!/usr/bin/env bash
# Suite de aceptación del plan "Migración de nixFlake a tack 2.0 + flake-parts híbrido".
# Cada función task_Tx_y cubre los criterios verificables de esa tarea del plan.
#
# Uso:
#   ./tests/plan-check.sh                 # todo: estático + eval + builds/paridad (excepto runtime y T5.2)
#   ./tests/plan-check.sh --fast          # solo estático/eval (omite builds/paridad)
#   ./tests/plan-check.sh --full          # incluye T5.2 (clon limpio + offline)
#   ./tests/plan-check.sh --runtime       # incluye smoke runtime (sistema ya cambiado)
#   ./tests/plan-check.sh --only T1.1,T2 --fast
#   ./tests/plan-check.sh --list
#   ./tests/plan-check.sh --baseline      # (re)genera /tmp/base-* desde el tag pre-tack
#
# Salida TAP-like: "ok N - TAREA: detalle" / "not ok N - ..."; "ok ... # SKIP ..." para omitidos.
set -uo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$ROOT" || exit 1

PASS=0; FAIL=0; SKIP=0
TASK="global"
FAST=0; FULL=0; RUNTIME=0
ONLY=""
BASELINE_TAG="pre-tack"
BASE_DIR="/tmp"
PRE_WT="/tmp/nixflake-pre-tack"

usage() { sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; }

while [ $# -gt 0 ]; do
  case "$1" in
    --fast) FAST=1 ;;
    --full) FULL=1 ;;
    --runtime) RUNTIME=1 ;;
    --only) shift; ONLY="${1:-}" ;;
    --only=*) ONLY="${1#--only=}" ;;
    --list) LIST=1 ;;
    --baseline) BASELINE=1 ;;
    -h|--help) usage; exit 0 ;;
    *) echo "Argumento desconocido: $1" >&2; usage; exit 2 ;;
  esac
  shift
done

# ---------------------------------------------------------------- utilidades
pass() { PASS=$((PASS+1)); printf 'ok %d - %s: %s\n' "$((PASS+FAIL+SKIP))" "$TASK" "$*"; }
fail() { FAIL=$((FAIL+1)); printf 'not ok %d - %s: %s\n' "$((PASS+FAIL+SKIP))" "$TASK" "$*"; }
skip() { SKIP=$((SKIP+1)); printf 'ok %d - %s: # SKIP %s\n' "$((PASS+FAIL+SKIP))" "$TASK" "$*"; }

have() { [ -e "$1" ]; }
assert_file()  { if have "$1"; then pass "existe $1"; else fail "falta $1"; fi; }
assert_no_file() { if have "$1"; then fail "no debe existir $1"; else pass "eliminado $1"; fi; }
assert_dir()   { if [ -d "$1" ]; then pass "existe dir $1"; else fail "falta dir $1"; fi; }
assert_no_dir() { if [ -d "$1" ]; then fail "no debe existir dir $1"; else pass "eliminado dir $1"; fi; }
assert_grep() { # label patron rutas...
  local label="$1" pat="$2"; shift 2
  if grep -rqE -- "$pat" "$@" 2>/dev/null; then pass "$label"; else fail "$label (patrón '$pat' en $*)"; fi
}
assert_not_grep() { # label patron rutas...
  local label="$1" pat="$2"; shift 2
  if grep -rqE -- "$pat" "$@" 2>/dev/null; then fail "$label (encontrado '$pat' en $*)"; else pass "$label"; fi
}
assert_eq() { # label actual esperado
  if [ "$2" = "$3" ]; then pass "$1"; else fail "$1 (esperado '$3', obtenido '$2')"; fi
}
assert_move() { # old new label
  if ! have "$1" && have "$2"; then pass "${3:-movido $1 → $2}"; else fail "${3:-movido $1 → $2}"; fi
}
assert_in_manifest() { # host manifest-file modulo label
  local host="$1" file="$2" mod="$3" label="${4:-$2 incluye $3}"
  if grep -qF -- "$mod" "$file" 2>/dev/null && grep -qF -- "$host" "$file" 2>/dev/null; then
    pass "$label"
  else
    fail "$label"
  fi
}
assert_not_in_manifest() { # manifest-file modulo label
  local file="$1" mod="$2" label="${3:-$1 no incluye $2}"
  if grep -qF -- "$mod" "$file" 2>/dev/null; then fail "$label"; else pass "$label"; fi
}

nix_raw() { nix eval --raw "$1" --apply "$2" 2>/dev/null; }
nix_json() { nix eval --json "$1" --apply "$2" 2>/dev/null; }
hm_attr() { printf '%s#homeConfigurations."necro@%s".config.%s' "$ROOT" "$1" "$2"; }
sys_attr() { printf '%s#nixosConfigurations.%s.config.%s' "$ROOT" "$1" "$2"; }
pre_hm_attr() { printf '%s#homeConfigurations."necro@%s".config.%s' "$PRE_WT" "$1" "$2"; }
pre_sys_attr() { printf '%s#nixosConfigurations.%s.config.%s' "$PRE_WT" "$1" "$2"; }

heavy() { # label
  if [ "$FAST" = 1 ]; then skip "$1 (--fast)"; return 1; fi
  return 0
}
full_mode() { # label
  if [ "$FULL" != 1 ]; then skip "$1 (requiere --full)"; return 1; fi
  return 0
}
runtime_mode() { # label
  if [ "$RUNTIME" != 1 ]; then skip "$1 (requiere --runtime)"; return 1; fi
  return 0
}

require_baseline() {
  local f
  for f in /tmp/base-desktop /tmp/base-notebook /tmp/base-hm-desktop /tmp/base-hm-notebook \
           /tmp/base-hm-desktop-files.json /tmp/base-hm-notebook-files.json \
           /tmp/base-hm-desktop-sources.json /tmp/base-hm-desktop-pkgs.json \
           /tmp/base-hm-notebook-pkgs.json /tmp/base-system-desktop-pkgs.json \
           /tmp/base-system-notebook-pkgs.json; do
    if ! have "$f"; then
      fail "baseline ausente ($f). Ejecuta: ./tests/plan-check.sh --baseline"
      return 1
    fi
  done
  return 0
}

# Base = tag pre-tack. Genera /tmp/base-* completos.
cmd_baseline() {
  TASK="baseline"
  echo "# generando baseline desde $BASELINE_TAG en $PRE_WT" >&2
  git worktree remove -f "$PRE_WT" >/dev/null 2>&1 || true
  rm -rf "$PRE_WT"
  git worktree add -f "$PRE_WT" "$BASELINE_TAG" >/dev/null || { echo "no se pudo crear worktree" >&2; exit 1; }
  ( cd "$PRE_WT" && git add -A >/dev/null 2>&1 || true )
  nix build "$PRE_WT#nixosConfigurations.desktop.config.system.build.toplevel" --out-link /tmp/base-desktop || exit 1
  nix build "$PRE_WT#nixosConfigurations.notebook.config.system.build.toplevel" --out-link /tmp/base-notebook || exit 1
  nix build "$PRE_WT#homeConfigurations.\"necro@desktop\".activationPackage" --out-link /tmp/base-hm-desktop || exit 1
  nix build "$PRE_WT#homeConfigurations.\"necro@notebook\".activationPackage" --out-link /tmp/base-hm-notebook || exit 1
  nix eval --json "$(pre_hm_attr desktop home.file)" --apply 'x: builtins.sort builtins.lessThan (builtins.attrNames x)' > /tmp/base-hm-desktop-files.json
  nix eval --json "$(pre_hm_attr notebook home.file)" --apply 'x: builtins.sort builtins.lessThan (builtins.attrNames x)' > /tmp/base-hm-notebook-files.json
  nix eval --json "$(pre_hm_attr desktop home.file)" --apply 'x: builtins.mapAttrs (n: v: toString (v.source or "")) x' > /tmp/base-hm-desktop-sources.json
  nix eval --json "$(pre_hm_attr desktop home.packages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)' > /tmp/base-hm-desktop-pkgs.json
  nix eval --json "$(pre_hm_attr notebook home.packages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)' > /tmp/base-hm-notebook-pkgs.json
  nix eval --json "$(pre_sys_attr desktop environment.systemPackages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)' > /tmp/base-system-desktop-pkgs.json
  nix eval --json "$(pre_sys_attr notebook environment.systemPackages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)' > /tmp/base-system-notebook-pkgs.json
  readlink /run/current-system > /tmp/base-current-system.txt 2>/dev/null || true
  home-manager generations 2>/dev/null | head -3 > /tmp/base-hm-generations.txt || true
  echo "Baseline listo." >&2
}

# ----------------------------------------------------------- checks comunes
gen_hm_files() { nix eval --json "$(hm_attr "$1" home.file)" --apply 'x: builtins.sort builtins.lessThan (builtins.attrNames x)'; }
gen_hm_sources() { nix eval --json "$(hm_attr "$1" home.file)" --apply 'x: builtins.mapAttrs (n: v: toString (v.source or "")) x'; }
gen_hm_pkgs() { nix eval --json "$(hm_attr "$1" home.packages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)'; }
gen_sys_pkgs() { nix eval --json "$(sys_attr "$1" environment.systemPackages)" --apply 'x: builtins.sort builtins.lessThan (map (p: p.name) x)'; }

diff_json() { # base current label
  if diff -q "$1" "$2" >/dev/null 2>&1; then pass "$3"; else fail "$3 (diff: $(diff "$1" "$2" 2>/dev/null | head -6 | tr '\n' ' '))"; fi
}

# Compara contenido de sources de home.file; ignora hashes de /nix/store y el
# renombre de ruta nixFlake → nixFlake-tack (cambios intencionales de T1.4).
norm_text() { sed -E 's#/nix/store/[a-z0-9]{32}-#STORE/#g; s/nixFlake-tack/nixFlake/g'; }

source_equivalent() { # base_src new_src
  local b="$1" n="$2" rel
  if [ -f "$b" ] && [ -f "$n" ]; then
    diff -q <(norm_text < "$b") <(norm_text < "$n") >/dev/null 2>&1
  elif [ -d "$b" ] && [ -d "$n" ]; then
    diff -q <(cd "$b" && find . \( -type f -o -type l \) | sort) \
            <(cd "$n" && find . \( -type f -o -type l \) | sort) >/dev/null 2>&1 || return 1
    while IFS= read -r rel; do
      if [ -L "$b/$rel" ] && [ -L "$n/$rel" ]; then
        [ "$(readlink "$b/$rel")" = "$(readlink "$n/$rel")" ] || return 1
      elif [ -f "$b/$rel" ] && [ -f "$n/$rel" ]; then
        diff -q <(norm_text < "$b/$rel") <(norm_text < "$n/$rel") >/dev/null 2>&1 || return 1
      else
        return 1
      fi
    done < <(cd "$b" && find . \( -type f -o -type l \) | sort)
  else
    return 1
  fi
}

check_hm_sources() { # label base_json current_json
  local label="$1" base="$2" cur="$3" curjson pair key b n needle bad=0
  curjson="$(cat "$cur")"
  while IFS= read -r pair; do
    key="${pair#\"}"; key="${key%%\":\"*}"
    b="${pair#*\":\"}"; b="${b%\"}"
    needle="\"$key\":\""
    case "$key" in
      *niri/noctalia.kdl) continue ;;      # T3.6: artefacto generado
      *sioyek/prefs_user.config) continue ;; # T3.6: declara source del tema
      *noctalia/config.toml) continue ;;   # T3.6: common.toml read-only
      *noctalia-sync.*) continue ;;        # T3.6: sync eliminado
      *noctalia.service) continue ;;       # T3.6: KillMode=process (D13)
    esac
    if [[ "$curjson" != *"$needle"* ]]; then
      echo "  falta $key" >&2; bad=1; continue
    fi
    n="${curjson#*"$needle"}"; n="${n%%\"*}"
    if ! source_equivalent "$b" "$n"; then
      echo "  difiere $key: $b vs $n" >&2; bad=1
    fi
  done < <(grep -oE '"[^"]+":"[^"]*"' "$base")
  if [ "$bad" = 0 ]; then pass "$label"; else fail "$label (ver detalle arriba)"; fi
}

build_out() { # attr outlink label
  if nix build "$1" --out-link "$2" >/tmp/plan-check-build.log 2>&1; then pass "$3"; else fail "$3 (ver /tmp/plan-check-build.log)"; fi
}

assert_closure_parity() { # base-link new-link label allow_tack(0|1)
  local b="$1" n="$2" label="$3" allow="${4:-0}" d
  d="$(nix store diff-closures "$b" "$n" 2>/dev/null)"
  if [ -z "$d" ]; then
    pass "$label"
  elif [ "$allow" = 1 ] && [ -z "$(printf '%s\n' "$d" | grep -v 'tack')" ]; then
    pass "$label (solo tack)"
  elif [ "$allow" = 1 ] && [ -z "$(closure_residual "$d")" ]; then
    pass "$label (solo tack + deltas documentados T3.6)"
  else
    fail "$label (diferencias: $(printf '%s\n' "$d" | head -5 | tr '\n' ' '))"
  fi
}

# Deltas intencionales de T3.6 (noctalia B+E′): archivos nuevos, unidades y
# wrapper del sync eliminados, y sus deps (fzf/bc/tomlkit). Todo lo demás es
# una regresión de versión.
closure_residual() {
  printf '%s\n' "$1" | sed -E 's/\x1b\[[0-9;]*m//g' \
    | grep -vE '^tack: ' \
    | grep -vE '^(common\.toml|(hm_)?(desktop|notebook)\.toml|hm_\.configgtk[34]\.0gtk\.css|noctalia-capture\.py|community-plugins-[0-9a-f]+): ∅ → ε(,.*)?$' \
    | grep -vE '^(bc|fzf|hm_noctalia\.kdl|noctalia-sync\.(path|service)|python3\.13-tomlkit): [^ ]+ → ∅(,.*)?$' \
    | grep -vE ': -?[0-9.]+ [KMG]iB$' \
    | grep -E ': ' || true
}

# Claves cuyo alta/baja es intencional desde T3.6 (ver docs/noctalia-apps.md §7).
keys_diff() { # base_json current_json
  local filter='gtk-[34]\.0/gtk\.css|niri/noctalia\.kdl|noctalia/host\.toml|noctalia-sync\.(path|service)|default\.target\.wants/noctalia-sync\.path|noctalia/plugins/'
  diff -q <(tr ',' '\n' < "$1" | grep -vE "$filter") \
          <(tr ',' '\n' < "$2" | grep -vE "$filter") >/dev/null 2>&1
}

check_full_parity() { # label [allow_tack]
  local label="$1" allow="${2:-1}"
  require_baseline || return
  build_out "$ROOT#nixosConfigurations.desktop.config.system.build.toplevel" /tmp/chk-desktop "build desktop" || return
  build_out "$ROOT#nixosConfigurations.notebook.config.system.build.toplevel" /tmp/chk-notebook "build notebook" || return
  build_out "$ROOT#homeConfigurations.\"necro@desktop\".activationPackage" /tmp/chk-hm-desktop "build HM desktop" || return
  build_out "$ROOT#homeConfigurations.\"necro@notebook\".activationPackage" /tmp/chk-hm-notebook "build HM notebook" || return
  assert_closure_parity /tmp/base-desktop /tmp/chk-desktop "closures desktop sin cambios" "$allow"
  assert_closure_parity /tmp/base-notebook /tmp/chk-notebook "closures notebook sin cambios" "$allow"
  assert_closure_parity /tmp/base-hm-desktop /tmp/chk-hm-desktop "closures HM desktop sin cambios" "$allow"
  assert_closure_parity /tmp/base-hm-notebook /tmp/chk-hm-notebook "closures HM notebook sin cambios" "$allow"
  gen_hm_files desktop > /tmp/chk-hm-desktop-files.json 2>/dev/null
  gen_hm_files notebook > /tmp/chk-hm-notebook-files.json 2>/dev/null
  gen_hm_sources desktop > /tmp/chk-hm-desktop-sources.json 2>/dev/null
  if keys_diff /tmp/base-hm-desktop-files.json /tmp/chk-hm-desktop-files.json; then pass "home.file keys desktop"; else fail "home.file keys desktop (difieren)"; fi
  if keys_diff /tmp/base-hm-notebook-files.json /tmp/chk-hm-notebook-files.json; then pass "home.file keys notebook"; else fail "home.file keys notebook (difieren)"; fi
  check_hm_sources "home.file sources desktop (contenido)" /tmp/base-hm-desktop-sources.json /tmp/chk-hm-desktop-sources.json
}

check_pkg_parity() { # label
  local label="$1" f
  gen_hm_pkgs desktop > /tmp/chk-hm-desktop-pkgs.json 2>/dev/null
  gen_hm_pkgs notebook > /tmp/chk-hm-notebook-pkgs.json 2>/dev/null
  gen_sys_pkgs desktop > /tmp/chk-sys-desktop-pkgs.json 2>/dev/null
  gen_sys_pkgs notebook > /tmp/chk-sys-notebook-pkgs.json 2>/dev/null
  # tack se instaló en T1.5 y es el único paquete extra permitido.
  for f in /tmp/chk-hm-desktop-pkgs.json /tmp/chk-hm-notebook-pkgs.json \
           /tmp/chk-sys-desktop-pkgs.json /tmp/chk-sys-notebook-pkgs.json; do
    sed -i 's/"tack-2\.0\.0",//; s/,"tack-2\.0\.0"//; s/"noctalia-sync",//; s/,"noctalia-sync"//; s/"noctalia-capture",//; s/,"noctalia-capture"//' "$f"
  done
  # Normaliza el baseline con los mismos criterios antes del diff.
  for pair in "hm-desktop:hm-desktop" "hm-notebook:hm-notebook" \
              "system-desktop:sys-desktop" "system-notebook:sys-notebook"; do
    local b="/tmp/base-${pair%%:*}-pkgs.json" c="/tmp/chk-${pair##*:}-pkgs.json"
    cp "$b" /tmp/base-norm.json
    sed -i 's/"noctalia-sync",//; s/,"noctalia-sync"//; s/"noctalia-capture",//; s/,"noctalia-capture"//' /tmp/base-norm.json
    diff_json /tmp/base-norm.json "$c" "paquetes ${pair%%:*} sin cambios"
  done
  diff_json /tmp/base-norm.json /tmp/chk-sys-notebook-pkgs.json "paquetes sistema notebook sin cambios ($label)"
}

check_clean_tree() {
  if [ -z "$(git status --porcelain)" ]; then pass "árbol git limpio"; else fail "árbol git sucio: $(git status --porcelain | head -3 | tr '\n' ' ')"; fi
}

# Cobertura: cuenta nombres únicos de paquetes en las listas baseline.
unique_pkg_count() {
  nix eval --raw --impure --expr '
    let
      fs = [
        /tmp/base-system-desktop-pkgs.json /tmp/base-system-notebook-pkgs.json
        /tmp/base-hm-desktop-pkgs.json /tmp/base-hm-notebook-pkgs.json
      ];
      lists = map (f: builtins.fromJSON (builtins.readFile f)) fs;
      names = builtins.concatLists lists;
      uniq = builtins.attrNames (builtins.listToAttrs (map (n: { name = n; value = null; }) names));
    in toString (builtins.length uniq)' 2>/dev/null
}

# ---------------------------------------------------------------- T1.1
task_T1_1() {
  local start=$FAIL
  assert_file .git/HEAD
  assert_eq "rama tack-hybrid" "$(git branch --show-current)" "tack-hybrid"
  if git rev-parse -q --verify refs/tags/pre-tack >/dev/null; then pass "tag pre-tack existe"; else fail "falta tag pre-tack"; fi
  assert_grep ".gitignore ignora .slim/deepwork/" '^\.slim/deepwork/$' .gitignore
  assert_grep ".gitignore ignora .tack/history/" '^\.tack/history/$' .gitignore
  assert_file docs/decisions.md
  assert_grep "decisions registra repo nuevo" 'nixFlake-tack' docs/decisions.md
  assert_file .slim/deepwork/tack-hybrid/progress.md
  assert_grep "router head deepwork" '^slug: tack-hybrid$' .slim/deepwork
  local f
  for f in /tmp/base-desktop /tmp/base-notebook /tmp/base-hm-desktop /tmp/base-hm-notebook \
           /tmp/base-hm-desktop-files.json /tmp/base-hm-notebook-files.json \
           /tmp/base-hm-desktop-sources.json /tmp/base-hm-desktop-pkgs.json \
           /tmp/base-hm-notebook-pkgs.json /tmp/base-system-desktop-pkgs.json \
           /tmp/base-system-notebook-pkgs.json; do
    if have "$f"; then pass "baseline presente $(basename "$f")"; else fail "baseline ausente $f"; fi
  done
}

# ---------------------------------------------------------------- T1.2
task_T1_2() {
  assert_file docs/inventory.md
  if ! have docs/inventory.md; then return; fi
  assert_grep "columnas del inventario" 'Paquete.*Clase.*Host' docs/inventory.md
  local p
  for p in spotifyd zoom opensnitch-ui devenv libreoffice gh libnotify btop playerctl wl-clipboard pavucontrol qalculate-qt pdf-thumbnailer; do
    assert_grep "inventario incluye $p" "(^|[ |\`])$p([ |\`]|$)" docs/inventory.md
  done
  assert_grep "obs marcado muerto/no instalado" '[Oo][Bb][Ss].*(muerto|no instalado)' docs/inventory.md
  assert_grep "totales sistema 219/203" '219.*203|203.*219' docs/inventory.md
  assert_grep "totales HM 63/63" '63.*63' docs/inventory.md
  local uniq rows
  uniq="$(unique_pkg_count)"; rows="$(grep -cE '^\|' docs/inventory.md)"
  if [ -n "$uniq" ] && [ "$rows" -ge "$uniq" ] && [ "$rows" -le "$((uniq+5))" ]; then
    pass "cobertura de paquetes ($rows filas >= $uniq únicos)"
  else
    fail "cobertura de paquetes (filas=$rows, únicos=$uniq)"
  fi
}

# ---------------------------------------------------------------- T1.3
task_T1_3() {
  assert_file .tack/pins.toml
  assert_file .tack/pins.lock.json
  assert_file .tack/default.nix
  if ! have .tack/pins.toml; then return; fi
  local n
  n="$(grep -cE '^\[inputs\.' .tack/pins.toml)"
  assert_eq "18 pins" "$n" "18"
  assert_grep "nixpkgs sigue nixos-26.11" '^url = "github:NixOS/nixpkgs/nixos-26.11"$' .tack/pins.toml
  assert_grep "nixpkgs 26.11 en lock" '"rev": "a70507a5bf7d2cf17e49402ec3da4471a4d2867d"' .tack/pins.lock.json
  assert_grep "home-manager sigue release-26.11" '^url = "github:nix-community/home-manager/release-26.11"$' .tack/pins.toml
  assert_grep "home-manager release en lock" '"rev": "9119e111003c5f7bacaf5c51e554f93d8c32f1f1"' .tack/pins.lock.json
  assert_grep "nixpkgs-noctalia en lock" '"rev": "3ec636362e1816bc2f0888fa0fa2c69f1bc9e504"' .tack/pins.lock.json
  assert_not_grep "kernel sin pin" '^\[inputs\.kernel\]' .tack/pins.toml
  assert_not_grep "kernel fuera del lock" '"kernel": \{' .tack/pins.lock.json
  assert_not_grep "noctalia sin rev fija" '8682987d4727463429625073a62c0e96ad10b61e' .tack/pins.toml
  assert_grep "noctalia sigue repo" '^url = "github:noctalia-dev/noctalia"$' .tack/pins.toml
  assert_grep "noctalia en lock" '"noctalia": \{' .tack/pins.lock.json
  assert_grep "all_follow" 'nixpkgs *= *\[ *"nixpkgs", *"nixpkgs-stable", *"nixpkgs-unstable" *\]' .tack/pins.toml
  assert_not_grep "sin pins congelados" 'frozen = true' .tack/pins.toml
  assert_not_grep "dsh sin rev fija" '2786a2a72088ecf32aea5b3ec52099e6a7cff78f' .tack/pins.toml
  assert_not_grep "opencode sin rev fija" 'a0afafe4d69778808bdfa2164fb44fe1e5f0e84e' .tack/pins.toml
  assert_not_grep "tack sin rev fija" '9402a3b42d9638ab71c08a074e4755730ecb7a61' .tack/pins.toml
  assert_grep "apps siguen nixpkgs-unstable" '^url = "github:NixOS/nixpkgs/nixpkgs-unstable"$' .tack/pins.toml
  assert_not_grep "tack sin pin dedicado" '^\[inputs\.tack\]' .tack/pins.toml
  assert_grep "dsh en lock" '"dsh": \{' .tack/pins.lock.json
  assert_grep "opencode en lock" '"opencode": \{' .tack/pins.lock.json
  assert_not_grep "tack fuera del lock" '"tack": \{' .tack/pins.lock.json
  local fetch nar
  fetch="$(grep -cE '^type = "fetch"' .tack/pins.toml)"
  assert_eq "9 skills fetch" "$fetch" "9"
  nar="$(grep -c 'narHash' .tack/pins.lock.json)"
  if [ "$nar" -ge 18 ]; then pass "lock con narHash ($nar)"; else fail "lock sin narHash suficientes ($nar)"; fi
  assert_grep "grupo apps" 'group = "apps"' .tack/pins.toml
  assert_not_grep "sin pin en grupo hardware" 'group = "hardware"' .tack/pins.toml
  assert_grep "grupo skills" 'group = "skills"' .tack/pins.toml
}

# ---------------------------------------------------------------- T1.4
task_T1_4() {
  local start=$FAIL
  assert_file flake.nix
  assert_file modules/features/base/default.nix
  assert_file modules/features/base-home/default.nix
  assert_file modules/hosts/desktop.nix
  assert_file modules/hosts/notebook.nix
  assert_file modules/hosts/home.nix
  assert_grep "flake importa .tack" 'import \./\.tack' flake.nix
  assert_grep "flake usa flake-parts" 'flake-parts\.lib\.mkFlake' flake.nix
  assert_grep "flake usa import-tree" 'import-tree' flake.nix
  assert_grep "flake inyecta self" 'pins // \{ inherit self; \}' flake.nix
  assert_grep "manifest desktop" 'nixosConfigurations\.desktop' modules/hosts/desktop.nix
  assert_grep "manifest notebook" 'nixosConfigurations\.notebook' modules/hosts/notebook.nix
  assert_grep "manifest home" 'homeConfigurations\."necro@desktop"' modules/hosts/home.nix
  assert_grep "allowUnfree en HM" 'config\.allowUnfree = true' modules/hosts/home.nix
  assert_grep "pkgs-unstable por host" 'pkgs-unstable = import inputs\.unstable' modules/hosts/desktop.nix
  assert_grep "base pass-through" 'nixosModules\.base = import' modules/features/base/default.nix
  assert_grep "base-home declara módulo" 'flake\.homeManagerModules\.base-home' modules/features/base-home/default.nix
  assert_grep "base-home importa shared" 'home-manager/shared/default\.nix' modules/features/base-home/default.nix
  assert_not_grep "hosts ya no importan shared" 'shared/default\.nix' nixos/hosts home-manager/hosts
  assert_not_grep "pins viejos renombrados" 'inputs\.(nixpkgs-kernel|nixpkgs-dsh|nixpkgs-opencode|nixpkgs-unstable)' nixos home-manager
  assert_grep "kernel LTS 6.18 de 26.11" 'linuxPackages_6_18' nixos/hosts
  assert_grep "usa inputs.dsh" 'inputs\.dsh' modules/features/dsh/_impl/home.nix
  assert_grep "usa inputs.opencode" 'inputs\.opencode' modules/features/opencode/_impl/home.nix
  local hits bad
  hits="$(grep -rhoE 'nixFlake[^ ]*' home-manager README.md 2>/dev/null | sort -u)"
  bad="$(printf '%s\n' "$hits" | grep -vE 'nixFlake-tack|nixFlake\b' || true)"
  if [ -z "$bad" ]; then pass "rutas apuntan a nixFlake-tack"; else fail "rutas viejas: $bad"; fi
  assert_not_grep "noctalia sin flakeDir (T3.6)" 'flakeDir' modules/features/noctalia
  assert_grep "noctalia-capture presente" 'noctalia-capture' modules/features/noctalia/_impl/module.nix
  assert_grep "scripts FLAKE_DIR nuevo" 'nixFlake-tack' modules/features/scripts/_impl/scripts.nix
  assert_grep "aliases nuevos" 'nixFlake-tack' home-manager/shared/default.nix
  if [ "$FAIL" -eq "$start" ] && heavy "T1.4 builds+paridad"; then
    if require_baseline; then
      if nix flake check >/tmp/plan-check-flakecheck.log 2>&1; then pass "nix flake check"; else fail "nix flake check (ver /tmp/plan-check-flakecheck.log)"; fi
      check_full_parity "T1.4" 1
    fi
  fi
}

# ---------------------------------------------------------------- T1.5
task_T1_5() {
  local start=$FAIL
  assert_file modules/features/tack/default.nix
  if ! have modules/features/tack/default.nix; then return; fi
  assert_grep "cache manic" 'cache\.manic\.systems' modules/features/tack/default.nix
  assert_grep "clave manic" 'cache\.manic\.systems-1:s6OZanN8Us8vRi0jVivP3qlMn0cYHBjBALKrNe5nH8s=' modules/features/tack/default.nix
  assert_grep "extra-substituters" 'extra-substituters' modules/features/tack/default.nix
  assert_grep "tack enable" 'programs\.tack\.enable = true' modules/features/tack/default.nix
  assert_grep "tack 2.0 de nixpkgs-unstable" 'inputs\.unstable\.legacyPackages.*\.tack' modules/features/tack/default.nix
  assert_not_grep "sin pin tact dedicado" 'inputs\.tack\.packages' modules/features/tack/default.nix
  assert_grep "desktop incluye tack" 'self\.nixosModules\.tack' modules/hosts/desktop.nix
  assert_grep "notebook incluye tack" 'self\.nixosModules\.tack' modules/hosts/notebook.nix
  if [ "$FAIL" -eq "$start" ] && heavy "T1.5 eval/build"; then
    local v
    v="$(nix_raw "$(sys_attr desktop programs.tack.package.version)" 'x: x' 2>/dev/null)"
    assert_eq "tack 2.0.0" "$v" "2.0.0"
    if require_baseline; then
      build_out "$ROOT#nixosConfigurations.desktop.config.system.build.toplevel" /tmp/chk15-desktop "build desktop con tack"
      build_out "$ROOT#nixosConfigurations.notebook.config.system.build.toplevel" /tmp/chk15-notebook "build notebook con tack"
      assert_closure_parity /tmp/base-desktop /tmp/chk15-desktop "sistema desktop: solo tack" 1
      assert_closure_parity /tmp/base-notebook /tmp/chk15-notebook "sistema notebook: solo tack" 1
    fi
  fi
}

# ---------------------------------------------------------------- T1.6
task_T1_6() {
  if git rev-parse -q --verify refs/tags/fase-1 >/dev/null; then pass "tag fase-1 existe"; else fail "falta tag fase-1"; fi
  assert_grep "decisions nota paridad fase 1" '(tack|paridad)' docs/decisions.md
  assert_grep "progress en fase 1/2+" '(fase 1|fase: 1|Fase 1|status: completed)' .slim/deepwork/tack-hybrid/progress.md
  check_clean_tree
}

# ---------------------------------------------------------------- T2.x
feature_static() { # nombre, módulos esperados (sys/home/ambos)
  local n="$1" kind="${2:-ambos}"
  assert_dir "modules/features/$n"
  assert_file "modules/features/$n/default.nix"
  if [ -f "modules/features/$n/default.nix" ]; then
    case "$kind" in
      sys)  assert_grep "$n declara nixosModule" 'flake\.nixosModules\.' "modules/features/$n/default.nix" ;;
      home) assert_grep "$n declara homeManagerModule" 'flake\.homeManagerModules\.' "modules/features/$n/default.nix" ;;
      ambos) assert_grep "$n declara ambos" 'flake\.nixosModules\.' "modules/features/$n/default.nix"; assert_grep "$n declara home" 'flake\.homeManagerModules\.' "modules/features/$n/default.nix" ;;
    esac
  fi
}
feature_parity() { # label
  local label="$1"
  heavy "$label builds+paridad" || return
  require_baseline && check_full_parity "$label" 1
}

task_T2_1() {
  local start=$FAIL
  feature_static niri ambos
  assert_file modules/features/niri/_impl/system.nix
  assert_file modules/features/niri/_impl/home.nix
  assert_dir modules/features/niri/config
  local kdl=0; [ -d modules/features/niri/config ] && kdl="$(ls modules/features/niri/config/*.kdl 2>/dev/null | wc -l)"
  assert_eq "7 dotfiles niri (noctalia.kdl es artefacto)" "$kdl" "7"
  assert_no_file nixos/modules/niri.nix
  assert_no_file home-manager/modules/niri.nix
  assert_no_dir home-manager/config/niri
  assert_in_manifest desktop modules/hosts/desktop.nix 'self.nixosModules.niri' "desktop usa niri sys"
  assert_in_manifest notebook modules/hosts/notebook.nix 'self.nixosModules.niri' "notebook usa niri sys"
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.niri' "home usa niri"
  assert_not_grep "shared ya no importa niri" 'niri\.nix' nixos/hosts/shared/default.nix home-manager/shared/default.nix
  assert_grep "sources niri corregidas" 'source = \.\./config/.*\.kdl' modules/features/niri/_impl/home.nix
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.1 niri"; fi
}

task_T2_2() {
  local start=$FAIL
  feature_static noctalia home
  assert_file modules/features/noctalia/_impl/module.nix
  assert_file modules/features/noctalia/_impl/plugins.nix
  assert_no_file home-manager/modules/noctalia.nix
  assert_no_file home-manager/modules/noctalia-plugins.nix
  assert_no_dir home-manager/config/noctalia
  assert_grep "default importa module+plugins" 'imports = \[ \./_impl/module\.nix \./_impl/plugins\.nix \]' modules/features/noctalia/default.nix
  assert_grep "module path scripts" '\.\./config/scripts/noctalia-capture\.py' modules/features/noctalia/_impl/module.nix
  assert_grep "module path common.toml" '\.\./config/common\.toml' modules/features/noctalia/_impl/module.nix
  assert_grep "module path templates" '\.\./config/templates' modules/features/noctalia/_impl/module.nix
  assert_grep "plugins path host.toml" 'config/hosts/\$\{hostname\}\.toml' modules/features/noctalia/_impl/plugins.nix
  assert_not_grep "notebook sin override de settings" 'programs\.noctalia\.settings' home-manager/hosts/notebook/default.nix
  assert_not_grep "HM shared sin noctalia" 'modules/noctalia' home-manager/shared/default.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.noctalia' "home usa noctalia"
  if [ "$FAIL" -eq "$start" ] && heavy "T2.2 eval noctalia-sync"; then
    local r
    r="$(nix_json "$(hm_attr desktop home.packages)" 'ps: builtins.any (p: p.name == "noctalia-capture") ps' 2>/dev/null)"
    assert_eq "noctalia-capture en home.packages" "$r" "true"
    feature_parity "T2.2 noctalia"
  fi
}

task_T2_3() {
  local start=$FAIL
  local n
  for n in kitty zathura sioyek; do feature_static "$n" home; done
  assert_no_file home-manager/modules/sioyek.nix
  assert_not_grep "shared sin kitty home.file" '"\.config/kitty/kitty\.conf"' home-manager/shared/default.nix
  assert_not_grep "shared sin zathura home.file" '"\.config/zathura/zathurarc"' home-manager/shared/default.nix
  assert_not_grep "shared sin sioyek home.file" '"\.config/sioyek/(keys|prefs)_user\.config"' home-manager/shared/default.nix
  assert_not_grep "dump sin kitty" '^[[:space:]]*kitty[[:space:]]' home-manager/shared/default.nix
  assert_not_grep "dump sin zathura" '^[[:space:]]*zathura[[:space:]]' home-manager/shared/default.nix
  for n in kitty zathura sioyek; do
    assert_grep "home usa $n" "self\.homeManagerModules\.$n" modules/hosts/home.nix
  done
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.3 terminal/visores"; fi
}

task_T2_4() {
  local start=$FAIL
  feature_static nvim home
  assert_file modules/features/nvim/_impl/home.nix
  assert_no_file home-manager/modules/nvim.nix
  assert_no_dir home-manager/config/nvim
  assert_grep "nvim sources corregidas" 'source = \.\./config/' modules/features/nvim/_impl/home.nix
  assert_grep "nvim conserva force" 'force = true' modules/features/nvim/_impl/home.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.nvim' "home usa nvim"
  assert_not_grep "HM shared sin nvim" 'nvim\.nix' home-manager/shared/default.nix
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.4 nvim"; fi
}

task_T2_5() {
  local start=$FAIL
  feature_static opencode home
  assert_file modules/features/opencode/_impl/home.nix
  assert_file modules/features/wolfram/_impl/wolfram-engine.nix
  assert_no_file home-manager/modules/opencode.nix
  assert_no_dir home-manager/opencode-plugins
  assert_grep "wolfram path" '\.\./\.\./wolfram/_impl/wolfram-engine\.nix' modules/features/opencode/_impl/home.nix
  assert_grep "plugins path" '\.\./plugins/' modules/features/opencode/_impl/home.nix
  assert_not_grep "sin pin viejo opencode" 'nixpkgs-opencode' modules/features/opencode home-manager
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.opencode' "home usa opencode"
  if [ "$FAIL" -eq "$start" ] && heavy "T2.5 eval skills/plugins"; then
    local s p
    s="$(nix_raw "$(hm_attr desktop programs.opencode.skills)" 'x: toString (builtins.length (builtins.attrNames x))')"
    assert_eq "14 skills" "$s" "14"
    p="$(nix_raw "$(hm_attr desktop programs.opencode.settings.plugins)" 'x: toString (builtins.length x)')"
    assert_eq "10 plugins" "$p" "10"
    feature_parity "T2.5 opencode"
  fi
}

task_T2_6() {
  local start=$FAIL
  feature_static dsh home
  assert_file modules/features/dsh/_impl/home.nix
  assert_no_file home-manager/modules/dsh.nix
  assert_grep "dsh usa pin propio" 'inputs\.dsh' modules/features/dsh/_impl/home.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.dsh' "home usa dsh"
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.6 dsh"; fi
}

task_T2_7() {
  local start=$FAIL
  feature_static firefox home
  assert_no_file home-manager/modules/firefox.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.firefox' "home usa firefox"
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.7 firefox"; fi
}

task_T2_8() {
  local start=$FAIL
  feature_static scripts home
  assert_file modules/features/scripts/_impl/scripts.nix
  assert_no_file home-manager/modules/scripts.nix
  assert_grep "shared importa scripts nuevo" 'modules/features/scripts/_impl/scripts\.nix' home-manager/shared/default.nix
  assert_grep "base-home tiene paquetes" 'home\.packages' modules/features/base-home/default.nix
  assert_grep "opensnitch en base-home" 'opensnitch-ui' modules/features/base-home/default.nix
  assert_grep "home usa scripts" 'self\.homeManagerModules\.scripts' modules/hosts/home.nix
  if [ "$FAIL" -eq "$start" ] && heavy "T2.8 paridad paquetes"; then
    require_baseline && check_pkg_parity "T2.8"
    feature_parity "T2.8 scripts/base-home"
  fi
}

task_T2_9() {
  local start=$FAIL
  feature_static spotifyd home
  assert_no_file home-manager/modules/spotifyd.nix
  assert_grep "spotifyd usa hostname" 'hostname' modules/features/spotifyd/_impl/home.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.spotifyd' "home usa spotifyd"
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T2.9 spotifyd"; fi
}

task_T2_10() {
  if git rev-parse -q --verify refs/tags/fase-2 >/dev/null; then pass "tag fase-2 existe"; else fail "falta tag fase-2"; fi
  assert_grep "progress fase 2+" '(fase 2|fase: 2|Fase 2|status: completed)' .slim/deepwork/tack-hybrid/progress.md
  if heavy "T2.10 gate"; then
    if require_baseline; then
      check_full_parity "T2.10" 1
      check_pkg_parity "T2.10"
    fi
  fi
  check_clean_tree
}

# ---------------------------------------------------------------- T3.x
task_T3_1() {
  local start=$FAIL n
  for n in audio bluetooth locale services firewall containers vm; do
    feature_static "$n" sys
    assert_no_file "nixos/modules/$n.nix"
    assert_in_manifest desktop modules/hosts/desktop.nix "self.nixosModules.$n" "desktop usa $n"
    assert_in_manifest notebook modules/hosts/notebook.nix "self.nixosModules.$n" "notebook usa $n"
  done
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T3.1 servicios base"; fi
}

task_T3_2() {
  local start=$FAIL n
  for n in bootloader nvidia displayManager fileManager; do
    feature_static "$n" sys
    assert_no_file "nixos/modules/$n.nix"
  done
  assert_in_manifest desktop modules/hosts/desktop.nix 'self.nixosModules.nvidia' "desktop usa nvidia"
  assert_in_manifest notebook modules/hosts/notebook.nix 'self.nixosModules.bootloader' "notebook usa bootloader"
  if [ "$FAIL" -eq "$start" ] && heavy "T3.2 fuga de hardware"; then
    local duid
    duid="$(nix_raw '.#nixosConfigurations.desktop.config.fileSystems."/".device' 'x: x')"
    if [ -n "$duid" ] && nix eval --json '.#nixosConfigurations.notebook.config.fileSystems' 2>/dev/null | grep -qF "$duid"; then
      fail "fuga: UUID de / de desktop en notebook"
    else
      pass "sin fuga de UUID de / desktop→notebook"
    fi
    local dg ng
    dg="$(nix_raw '.#nixosConfigurations.desktop.config.boot.loader.grub.device' 'x: x' 2>/dev/null || true)"
    ng="$(nix_raw '.#nixosConfigurations.notebook.config.boot.loader.grub.device' 'x: x' 2>/dev/null || true)"
    if [ -z "$dg" ] && [ -z "$ng" ]; then skip "grub.device no evaluable (EFI)"; else
      if [ -n "$dg" ] && [ "$dg" = "$ng" ]; then fail "grub.device idéntico en ambos hosts ($dg)"; else pass "grub.device distinto o vacío"; fi
    fi
    feature_parity "T3.2 hardware"
  fi
}

task_T3_3() {
  local start=$FAIL n
  # steam y freecad son módulos de sistema; zoom tiene sistema + usuario.
  for n in steam freecad; do feature_static "$n" sys; done
  feature_static zoom ambos
  assert_no_file nixos/modules/steam.nix
  assert_no_file nixos/modules/zoom.nix
  assert_no_file nixos/modules/freecad.nix
  assert_no_file home-manager/modules/zoom.nix
  assert_in_manifest necro modules/hosts/home.nix 'self.homeManagerModules.zoom' "home usa zoom"
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T3.3 steam/zoom/freecad"; fi
}

task_T3_4() {
  assert_no_file home-manager/modules/obs.nix
  assert_no_dir home-manager/config/neovim
  assert_no_dir home-manager/config/waybar
  assert_grep "decisions canales/revs" '(canales|revs|channel)' docs/decisions.md
  assert_grep "kernel frozen documentado" '(kernel|Kernel).*(frozen|frozen = true|6\.18)' docs/decisions.md
  assert_grep "dedup documentado" '(dedup|tack look)' docs/decisions.md
  local start=$FAIL
  if [ "$FAIL" -eq "$start" ] && heavy "T3.4 paridad"; then
    require_baseline && check_full_parity "T3.4" 1
  fi
}

task_T3_5() {
  assert_file docs/noctalia-apps.md
  if have docs/noctalia-apps.md; then
    assert_grep "matriz plantilla/output" '(Plantilla|template).*(Output|output)' docs/noctalia-apps.md
    assert_grep "dueño clasificado" '(dueño|owner|clasific)' docs/noctalia-apps.md
    assert_grep "recomendación B/C/E" '(Modelo B|modelo B|B \+|recomend)' docs/noctalia-apps.md
  fi
  assert_grep "decisión de modelo registrada" '(Modelo elegido|modelo elegido|Modelo de sync)' docs/decisions.md
}

task_T3_6() {
  local start=$FAIL
  assert_not_grep "sin flakeDir" 'flakeDir' modules/features/noctalia modules/features/niri
  assert_not_grep "sin storeRoot" 'storeRoot' modules/features/noctalia modules/features/niri
  assert_not_grep "sin force en configs noctalia/niri" "force = true;" modules/features/noctalia modules/features/niri
  if grep -q 'Modelo elegido.*B' docs/decisions.md 2>/dev/null; then
    assert_not_grep "modelo B: sin noctalia-sync" 'noctalia-sync' modules/features/noctalia modules/features/niri
    assert_grep "modelo B: capture presente" 'noctalia-capture' modules/features/noctalia/_impl/module.nix
  fi
  assert_grep "cambios home.file documentados" 'home\.file' docs/noctalia-apps.md
  if [ "$FAIL" -eq "$start" ] && heavy "T3.6 eval/build noctalia"; then
    local src
    src="$(nix_raw "$(hm_attr desktop xdg.configFile.\"noctalia/config.toml\".source)" 'x: x' 2>/dev/null || true)"
    case "$src" in
      /nix/store/*) pass "config.toml read-only del store" ;;
      *) fail "config.toml no apunta al store ($src)" ;;
    esac
    # T3.6 cambia a propósito claves de home.file (gtk.css, host.toml, niri
    # noctalia.kdl); la paridad se limita a versiones de los closures.
    if require_baseline; then
      build_out "$ROOT#nixosConfigurations.desktop.config.system.build.toplevel" /tmp/chk-desktop "build desktop" || return
      build_out "$ROOT#nixosConfigurations.notebook.config.system.build.toplevel" /tmp/chk-notebook "build notebook" || return
      build_out "$ROOT#homeConfigurations.\"necro@desktop\".activationPackage" /tmp/chk-hm-desktop "build HM desktop" || return
      build_out "$ROOT#homeConfigurations.\"necro@notebook\".activationPackage" /tmp/chk-hm-notebook "build HM notebook" || return
      assert_closure_parity /tmp/base-desktop /tmp/chk-desktop "closures desktop sin cambios" 1
      assert_closure_parity /tmp/base-notebook /tmp/chk-notebook "closures notebook sin cambios" 1
      # HM: T3.6 agrega archivos (common/host/gtk.css) y quita bc/fzf que solo
      # usaba el wrapper noctalia-sync eliminado. Cualquier otra diferencia falla.
      local hm_bad
      hm_bad="$( { nix store diff-closures /tmp/base-hm-desktop /tmp/chk-hm-desktop; nix store diff-closures /tmp/base-hm-notebook /tmp/chk-hm-notebook; } 2>/dev/null \
        | sed -E 's/\x1b\[[0-9;]*m//g' \
        | grep -vE '^(common\.toml|(hm_)?(desktop|notebook)\.toml|hm_\.configgtk[34]\.0gtk\.css|noctalia-capture\.py|community-plugins-[0-9a-f]+): ∅ → ε(,.*)?$' \
        | grep -vE '^(bc|fzf|hm_noctalia\.kdl|noctalia-sync\.(path|service)|python3\.13-tomlkit): [^ ]+ → ∅(,.*)?$' \
        | grep -vE ': -?[0-9.]+ [KMG]iB$' \
        | grep -E ': ' || true )"
      if [ -z "$hm_bad" ]; then pass "closures HM solo deltas esperados"; else fail "closures HM con deltas no esperados: $hm_bad"; fi
    fi
  fi
}

task_T3_7() {
  assert_grep "README estructura" '(modules/features|features auto|import-tree)' README.md
  assert_grep "README tack update" 'tack update' README.md
  assert_grep "README tack undo" 'tack undo' README.md
  assert_grep "README kernel frozen" '(kernel|Kernel).*(frozen|6\.18)' README.md
  assert_grep "decisions noctalia" '(Noctalia|noctalia)' docs/decisions.md
  if git rev-parse -q --verify refs/tags/fase-3 >/dev/null; then pass "tag fase-3 existe"; else fail "falta tag fase-3"; fi
}

# ---------------------------------------------------------------- T4.x
task_T4_1() {
  local start=$FAIL n
  for n in vlc nomacs mupdf spotatui kdenlive; do feature_static "$n" home; done
  assert_no_file home-manager/modules/kdenlive.nix
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T4.1 media"; fi
}

task_T4_2() {
  local start=$FAIL n
  for n in obsidian vscodium codex xournalpp krita; do feature_static "$n" home; done
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T4.2 productividad"; fi
}

task_T4_3() {
  local start=$FAIL n
  for n in osu-lazer librewolf wolfram; do feature_static "$n" home; done
  assert_file modules/features/wolfram/_impl/wolfram-engine.nix
  if [ "$FAIL" -eq "$start" ]; then feature_parity "T4.3 gaming/browser/wolfram"; fi
}

task_T4_4() {
  assert_not_grep "shared sin lista de paquetes" 'packages = with pkgs; \[' home-manager/shared/default.nix
  if git rev-parse -q --verify refs/tags/fase-4 >/dev/null; then pass "tag fase-4 existe"; else fail "falta tag fase-4"; fi
  assert_grep "progress fase 4+" '(fase 4|fase: 4|Fase 4|status: completed)' .slim/deepwork/tack-hybrid/progress.md
  if heavy "T4.4 gate"; then
    if require_baseline; then
      check_pkg_parity "T4.4"
      check_full_parity "T4.4" 1
      if nix flake check >/tmp/plan-check-flakecheck.log 2>&1; then pass "nix flake check"; else fail "nix flake check"; fi
    fi
  fi
  check_clean_tree
}

# ---------------------------------------------------------------- T5.x
task_T5_1() {
  if heavy "T5.1 matriz completa"; then
    if nix flake check >/tmp/plan-check-flakecheck.log 2>&1; then pass "nix flake check"; else fail "nix flake check"; fi
    require_baseline && check_full_parity "T5.1" 1
  fi
}

task_T5_2() {
  full_mode "T5.2 clon limpio" || return
  local clean=/tmp/nixflake-clean-check
  rm -rf "$clean"
  if git clone -q "$ROOT" "$clean"; then pass "clon limpio"; else fail "clon limpio"; return; fi
  if ( cd "$clean" && nix flake check >/tmp/plan-check-clean.log 2>&1 ); then pass "flake check en clon"; else fail "flake check en clon"; fi
  build_out "$clean#nixosConfigurations.desktop.config.system.build.toplevel" /tmp/f5-clean-desktop "clon: build desktop"
  build_out "$clean#nixosConfigurations.notebook.config.system.build.toplevel" /tmp/f5-clean-notebook "clon: build notebook"
  build_out "$clean#homeConfigurations.\"necro@desktop\".activationPackage" /tmp/f5-clean-hm "clon: build HM desktop"
  build_out "$clean#homeConfigurations.\"necro@notebook\".activationPackage" /tmp/f5-clean-hm-nb "clon: build HM notebook"
  if nix build --offline "$clean#nixosConfigurations.desktop.config.system.build.toplevel" --out-link /tmp/f5-clean-off-desktop >/tmp/plan-check-offline.log 2>&1; then
    pass "clon: build offline desktop"
  else
    fail "clon: build offline desktop (ver /tmp/plan-check-offline.log; ¿pin sin narHash?)"
  fi
  if nix build --offline "$clean#homeConfigurations.\"necro@desktop\".activationPackage" --out-link /tmp/f5-clean-off-hm >>/tmp/plan-check-offline.log 2>&1; then
    pass "clon: build offline HM desktop"
  else
    fail "clon: build offline HM desktop"
  fi
}

audio_ok() {
  { command -v pactl >/dev/null && pactl info >/dev/null 2>&1; } \
    || { command -v wpctl >/dev/null && wpctl status >/dev/null 2>&1; } \
    || { command -v pw-cli >/dev/null && pw-cli info 0 >/dev/null 2>&1; }
}

task_T5_3() {
  runtime_mode "T5.3 smoke desktop" || return
  [ "$(hostname)" = "desktop" ] || { skip "no estamos en desktop"; return; }
  local sys; sys="$(readlink /run/current-system 2>/dev/null)"
  case "$sys" in *nixos-system*) pass "sistema actual NixOS" ;; *) fail "sin sistema actual" ;; esac
  local k; k="$(uname -r)"
  case "$k" in *6.18.*) pass "kernel 6.18 ($k)" ;; *) fail "kernel inesperado: $k" ;; esac
  if command -v nvidia-smi >/dev/null && nvidia-smi >/dev/null 2>&1; then pass "nvidia-smi"; else fail "nvidia-smi"; fi
  if audio_ok; then pass "audio (pactl/wpctl/pw-cli)"; else fail "audio (pactl/wpctl/pw-cli)"; fi
  if [ -z "$(git status --porcelain)" ]; then pass "repo limpio tras uso"; else fail "repo sucio tras uso"; fi
  local f
  for f in ~/.config/kitty/kitty.conf ~/.config/niri/config.kdl ~/.config/noctalia/config.toml; do
    if [ -L "$f" ] && readlink "$f" | grep -q '^/nix/store/'; then pass "$f symlink al store"; else fail "$f no es symlink al store"; fi
  done
  if command -v noctalia >/dev/null; then pass "noctalia en PATH"; else fail "noctalia no en PATH"; fi
}

task_T5_4() {
  runtime_mode "T5.4 smoke notebook" || return
  if [ "$(hostname)" != "notebook" ]; then skip "no estamos en notebook"; return; fi
  local k; k="$(uname -r)"
  case "$k" in *6.18.*) pass "kernel 6.18 ($k)" ;; *) fail "kernel inesperado: $k" ;; esac
  if audio_ok; then pass "audio"; else fail "audio"; fi
  if [ -z "$(git -C "$ROOT" status --porcelain)" ]; then pass "repo limpio"; else fail "repo sucio"; fi
  if noctalia config validate >/dev/null 2>&1; then pass "noctalia config validate"; else fail "noctalia config validate"; fi
  local f
  for f in ~/.config/kitty/kitty.conf ~/.config/niri/config.kdl ~/.config/noctalia/config.toml ~/.config/noctalia/host.toml; do
    if [ -L "$f" ] && readlink "$f" | grep -q '^/nix/store/'; then pass "$f symlink al store"; else fail "$f no es symlink al store"; fi
  done
  if command -v noctalia-capture >/dev/null; then pass "noctalia-capture en PATH"; else fail "noctalia-capture no en PATH"; fi
}

task_T5_5() {
  assert_file docs/testing.md
  assert_grep "rollback documentado" '(--rollback|switch-generation)' docs/testing.md
}

task_T5_6() {
  assert_file docs/testing.md
  assert_grep "drills de tack" 'tack (look|update|undo|freeze)' docs/testing.md
  if git diff --exit-code -- .tack >/dev/null 2>&1; then pass "pins restaurados (sin diff)"; else fail "pins modificados sin commit"; fi
  if git rev-parse -q --verify refs/tags/fase-5 >/dev/null; then pass "tag fase-5 existe"; else fail "falta tag fase-5"; fi
}

# ---------------------------------------------------------------- T6.x
task_T6_1() {
  assert_file docs/debugging.md
  assert_grep "protocolo causa raíz" '(causa raíz|root cause|systematic-debugging)' docs/debugging.md
  assert_grep "evidencia show-trace/journalctl" '(show-trace|journalctl|nix log)' docs/debugging.md
}

task_T6_2() {
  assert_file docs/debugging.md
  local p
  for p in 'infinite recursion' 'unfree' 'home\.file' 'noctalia' 'NVIDIA' 'rollback'; do
    assert_grep "playbook cubre $p" "$p" docs/debugging.md
  done
}

task_T6_3() {
  if git rev-parse -q --verify refs/tags/v1 >/dev/null; then pass "tag v1 existe"; else fail "falta tag v1"; fi
  assert_grep "progress completado" '^status: completed' .slim/deepwork/tack-hybrid/progress.md
  assert_grep "README problemas conocidos" '(problemas conocidos|known issues)' README.md
  check_clean_tree
}

# ---------------------------------------------------------------- runner
ALL_TASKS=(
  T1.1 T1.2 T1.3 T1.4 T1.5 T1.6
  T2.1 T2.2 T2.3 T2.4 T2.5 T2.6 T2.7 T2.8 T2.9 T2.10
  T3.1 T3.2 T3.3 T3.4 T3.5 T3.6 T3.7
  T4.1 T4.2 T4.3 T4.4
  T5.1 T5.2 T5.3 T5.4 T5.5 T5.6
  T6.1 T6.2 T6.3
)

if [ "${LIST:-0}" = 1 ]; then printf '%s\n' "${ALL_TASKS[@]}"; exit 0; fi
if [ "${BASELINE:-0}" = 1 ]; then cmd_baseline; exit $?; fi

run_one() {
  local id="$1"
  TASK="$id"
  local fn="task_${id//./_}"
  if declare -F "$fn" >/dev/null; then "$fn"; else fail "sin implementación de check"; fi
}

selected=()
for t in "${ALL_TASKS[@]}"; do
  if [ -z "$ONLY" ]; then selected+=("$t"); continue; fi
  IFS=',' read -ra parts <<< "$ONLY"
  for p in "${parts[@]}"; do
    case "$t" in "$p"|"$p".*) selected+=("$t"); break ;; esac
  done
done
if [ "${#selected[@]}" -eq 0 ]; then echo "Ningún check coincide con --only '$ONLY'" >&2; exit 2; fi

echo "# plan-check $(date -Iseconds)"
for t in "${selected[@]}"; do run_one "$t"; done
echo "1..$((PASS+FAIL+SKIP))"
echo "# pass: $PASS  fail: $FAIL  skip: $SKIP"
[ "$FAIL" -eq 0 ]
