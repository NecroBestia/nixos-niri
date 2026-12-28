# Noctalia — apps, plantillas y modelo de sincronización (T3.5)

Fecha: 2026-12-12. Evaluación hecha sobre la config **evaluada** (`nix eval`), el
paquete `noctalia` del pin y el state dir real del desktop. No se modificó código
de producción; el prototipo vive solo en `/tmp`.

## 1. Capas reales

| Capa | Ruta | Dueño | Mutabilidad |
|---|---|---|---|
| Config curada | `~/.config/noctalia/*.toml` (HM `programs.noctalia.settings`) | Nix/HM | Hoy: copia escribible (activation). Objetivo: symlink read-only al store |
| Overlay de GUI | `~/.local/state/noctalia/settings.toml` | Noctalia (runtime) | Mutable; gana sobre la capa 1 |
| Artefactos de tema | `$XDG_CONFIG_HOME/<app>/...`, `$XDG_CACHE_HOME/...` | Plantillas de Noctalia | Regenerables en cada cambio de wallpaper |

Estado de la config curada: `config.toml` (desktop) y `configNotebook.toml`
(notebook) son TOMLs completos duplicados. `programs.noctalia.settings` se
despliega como `~/.config/noctalia/config.toml`, pero `_impl/module.nix:149-160`
lo fuerza y una activation lo convierte en archivo regular escribible.

## 2. Matriz plantilla ↔ output ↔ dueño

IDs habilitados hoy (evaluado desde el TOML activo):

- builtin: `gtk3`, `gtk4`, `niri`, `kitty`, `qt`, `starship` (**inválido**: no
  existe builtin `starship`; el ID se ignora).
- community desktop: `opencode`, `discord`, `neovim`, `obsidian`, `vscode`,
  `sioyek`, `zathura`, `papirus-icons`.
- community notebook: los mismos menos `discord`/`sioyek`, más `starship`
  (community, con `post_hook` roto: su `apply.sh` no existe en el template
  cacheado).
- user: `nvim-base16` en `[theme.templates.user]` (desktop y notebook).

| App | Plantilla (ID) | Input | Output(s) | requires_path | Hooks | Dueño HM hoy | Clase |
|---|---|---|---|---|---|---|---|
| niri | builtin `niri` | `niri.kdl` | `~/.config/niri/noctalia.kdl` (dynamic vía `apply.sh output`) | — | `apply.sh apply` añade `include "noctalia.kdl"` a `config.kdl`; `undo.sh` | HM despliega los 8 `.kdl` con `force` + activation los hace escribibles | (c) hook + activation mutan config HM; solo `noctalia.kdl` es generado |
| kitty | builtin `kitty` | `kitty.conf` del paquete | `~/.config/kitty/themes/noctalia.conf` | — | `apply.sh` reescribe `~/.config/kitty/kitty.conf` para asegurar el include; recarga con `SIGUSR1` | `kitty.conf` HM read-only; ya incluye `themes/noctalia.conf` | (b) con hook frágil: si el contenido difiere, `cat >` escribe al store y falla |
| gtk3/gtk4 | builtin `gtk3`/`gtk4` | `gtk3.css`/`gtk4.css` | `~/.config/gtk-{3,4}.0/noctalia.css` | — | `apply.sh` crea/añade `@import` en `gtk.css` (o reemplaza el symlink si es read-only) | `gtk.css` **no** es de HM (solo `settings.ini`) | (a) artefacto no trackeado; el hook escribe config de app fuera de HM |
| qt | builtin `qt` | `qtct.conf` | `qt5ct/colors/noctalia.conf`, `qt6ct/colors/noctalia.conf` | — | sin hook | HM configura Qt | (a) solo artefacto |
| nvim | user `nvim-base16` | `templates/nvim-base16.lua` (HM `~/.config/noctalia/templates`) | `/home/necro/.config/nvim/lua/noctalia.lua` (path absoluto hardcodeado) | — | `pkill -SIGUSR1 nvim` | `init.lua`/`lua/**` de HM; el output no | (a) correcto en concepto; ruta absoluta frágil |
| nvim (2.º) | community `neovim` (`nvim-base16`) | `matugen-template.lua` | `~/.config/nvim/lua/matugen.lua` | — | `apply.sh` | no cargado por `init.lua` | (d) generador duplicado y muerto |
| zathura | community `zathura` | `zathurarc` | `~/.config/zathura/noctaliarc` | `~/.config/zathura` | `apply.sh` recarga por D-Bus | `zathurarc` HM incluye `noctaliarc` | (b) patrón canónico |
| sioyek | community `sioyek` | `sioyek.config` | `~/.config/sioyek/themes/noctalia.config` | `~/.config/sioyek` | `apply.sh` convierte colores y **añade `source`** a `prefs_user.config` | `prefs_user.config` HM read-only; el `source` está comentado | (c) el hook intenta mutar un archivo HM y falla; el tema no se carga |
| opencode | community `opencode` | `opencode.json` | `~/.config/opencode/themes/matugen.json` | — | sin hook | No lo usa (`theme = monokai` en `cli.json`) | (d) output muerto |
| discord | community `discord` | varios CSS | `vesktop/webcord/themes/*` (incl. flatpak) | — | — | No HM; Vesktop flatpak existe | (a) artefacto válido, selección de variante ambigua |
| vscode | community `vscode` | `vscode.json` | extensiones `noctalia.noctaliatheme-0.0.5*` en `~/.vscode-oss`, `~/.vscode`, `~/.antigravity-ide` | los tres paths | — | No HM; VSCodium con extensión instalada | (a) artefacto válido |
| obsidian | community `obsidian` | `obsidian.css` | snippets dentro de cada vault (dynamic) | — | `apply.sh` busca `.obsidian` bajo `$HOME` (maxdepth 4) y muta `appearance.json` | No HM; el vault real está en `/mnt`, fuera de `$HOME` | (d) no encuentra el vault; si lo encontrara, mutaría datos de usuario |
| papirus-icons | community `papirus-icons` | `colors` | `colors-final` dentro del template cacheado | — | `apply.sh` hace `gsettings set ... icon-theme Papirus-*` | HM declara `Colloid` (dconf) | (a) artefacto de estado; pisa en runtime el icon theme de HM |
| starship | community `starship` | `starship.toml` | `$XDG_CACHE_HOME/noctalia/starship-palette.toml` | — | `post_hook`/`undo_hook` apuntan a `apply.sh`/`undo.sh` **ausentes** | `programs.starship` de HM | (d) roto y deshabilitado en desktop; en notebook habilita un hook inexistente |

Claves de `home.file` confirmadas contra el baseline: `config/niri/*.kdl`,
`config/kitty/kitty.conf`, `config/sioyek/{prefs,keys}_user.config` y
`config/zathura/zathurarc`. Ningún output de plantilla es clave de `home.file`;
los conflictos nacen de hooks que intentan escribir sobre esas claves o sobre
archivos de app fuera de HM.

## 3. Hallazgos de hooks (sin ejecutarlos)

- `niri/apply.sh`: solo debe crear el include si falta. Hoy nunca lo toca porque
  `config.kdl` ya lo declara; el problema real es la activation que convierte los
  8 `.kdl` en copias escribibles, no el hook.
- `kitty/apply.sh`: edita `kitty.conf`; con symlink al store la escritura falla
  (EROFS). Hoy no falla por casualidad: el include ya está y el `cmp` corta.
  Basta cambiar una línea de `kitty.conf` para romperlo.
- `gtk/apply.sh`: si `gtk.css` es symlink read-only, lo borra y escribe un
  archivo local con `@import`. Es la vía prevista por Noctalia, pero deja config
  de app fuera de HM.
- `sioyek/apply.sh`: añade `source ...` a `prefs_user.config`; el archivo HM es
  read-only y el `source` está comentado ⇒ el artefacto se genera pero sioyek no
  lo carga. Requiere declarar `source` en HM (como zathura) y quitar el append.
- `starship`: template community sin scripts de hook; habilitarlo produce errores
  silenciosos. En desktop además se lista como builtin (ID inexistente).
- `papirus-icons`: el output es un archivo interno del template; el efecto real
  es `gsettings set icon-theme`, que compite con el `iconTheme` declarado por HM.
- `obsidian`: `find $HOME -maxdepth 4` no alcanza `/mnt/.../NecrosVault`; mutar
  `appearance.json` de un vault sería además escritura en datos del usuario.

## 4. Prototipo B (solo lectura, en `/tmp`)

`noctalia config export merged` (el flag documentado `--credentials` ya no existe
en 5.x; no se usa) contra el TOML del repo, con diff semántico por claves
(`/tmp/opencode/noctalia-capture-proto.py`):

- agregadas por el overlay: 4 — todas de estado (`wallpaper.default.path`,
  `wallpaper.last.path`, `wallpaper.monitors.*.path`), que el sync ya excluye.
- cambiadas: 1 — `theme.wallpaper_scheme: vibrant → faithful`.
- borradas: 0.

Prueba de pérdida del merge add-only: se añadió una clave sintética al copiar el
repo a `/tmp` y el script la reporta como "presente en el repo y ausente del
merged". Es decir, una clave eliminada desde la GUI **nunca desaparece** del
repo con `noctalia-sync`; solo un diff explícito la haría visible.

Conclusión del prototipo: la exportación es fiable y headless; el problema no es
leer el merged, es que hoy el sync escribe el repo desde activation/systemd y su
merge no borra.

## 5. Evaluación de modelos

Criterios: pureza declarativa, revisabilidad, pérdida de datos, multi-host,
independencia de paths, UX diaria, esfuerzo de migración.

| Modelo | Pureza | Revisable | Pérdida | Multi-host | Paths | UX | Esfuerzo |
|---|---|---|---|---|---|---|---|
| A status quo | ✗ (activation/systemd escriben el repo) | ✗ (diff enterrado) | Sí (merge add-only) | Regular (flakeDir) | ✗ (`flakeDir`, store→repo) | Alta | 0 |
| B promoción manual | ✓ | ✓ (diff explícito) | No (el merged se puede volcar a `/tmp`) | ✓ | ✓ | Media (un comando + commit) | Medio |
| C staging automático | ✓ | ✓ (snapshot en state) | No | ✓ | ✓ | Alta | Alto |
| D write-through | ✗ | ✗ | No | ✗ | ✗ | Alta | Bajo |
| E config Nix | ✓ | ✓ | No | ✓ | ✓ | Media | Alto (398 líneas × 2 hosts) |
| E′ TOML + `[include]` por host | ✓ | ✓ | No | ✓ | ✓ | Media | Bajo/Medio |

Recomendación: **B + E′ + aislamiento de artefactos**.

- B: eliminar `noctalia-sync`, `noctaliaSync.flakeConfig`, `flakeDir`,
  `storeRoot` y las activations; añadir `noctalia-capture`, comando de solo
  lectura que imprime el merged y el diff contra el TOML del repo (nunca escribe).
  El usuario promueve a mano y commitea.
- E′: conservar la config curada como TOML (comentarios y orden valen), con un
  único `config.toml` base y un `host.toml` por host incluido vía `[include]`
  (o `lib.recursiveUpdate` si se migra a attrset). Elimina `configNotebook.toml`
  duplicado. Validar `autoload = false` no rompe los includes.
- Artefactos: ningún hook escribe en el store ni en claves de `home.file`; cada
  plantilla escribe solo su output dedicado. niri conserva 7 `.kdl` read-only;
  `noctalia.kdl` se crea vacío en activation **solo si falta** (bootstrap).
  kitty: user template sin hook que reescriba `kitty.conf` (o deshabilitar el
  builtin y recargar con `pkill -USR1`). gtk: HM despliega `gtk.css` con
  `@import url("noctalia.css")` y Noctalia solo genera `noctalia.css`. sioyek:
  declarar `source` en HM y quitar el append; zathura queda como patrón canónico.
  nvim: un solo generador (`noctalia.lua`, output derivado de
  `config.xdg.configHome`, sin path absoluto) y community `neovim` deshabilitado.
  opencode y obsidian: deshabilitar (outputs muertos). starship: quitar el ID
  inválido de builtin y deshabilitar el community roto. papirus: deshabilitar o
  aceptar que pisa el icon theme de HM. discord/vscode: mantener, son artefactos
  válidos fuera de HM; documentar la selección de variante.

## 6. Gate

T3.6 queda bloqueada hasta que el usuario apruebe el modelo. Opciones:

- **B + E′** (recomendado): promoción manual + TOML con include por host.
- **C**: staging automático en `$XDG_STATE_HOME/noctalia/capture/`.
- **A**: mantener el sync actual (documentando el riesgo de mutar el repo).

La aprobación y el modelo elegido se registran en `docs/decisions.md` antes de
tocar código.

## 7. Implementación T3.6 (modelo B + E′, aprobado 2026-12-12)

Elegido por el usuario: **B + E′**. Cambios aplicados:

- **Config curada read-only.** `config.toml` (deployed por
  `programs.noctalia.settings`) es `common.toml`; `host.toml` es
  `hosts/desktop.toml` o `hosts/notebook.toml` según `hostname`. El host
  declara `[include] autoload = false, files = ["config.toml"]` y gana sobre
  el común (el archivo que incluye gana). El split se verificó comparando el
  efectivo `common ∪ host` contra el TOML original: idéntico clave por clave.
  `config.toml` y `configNotebook.toml` se eliminaron; sus comentarios de
  diseño viven en este documento y en `docs/decisions.md`.
- **Sin sync.** Se eliminaron `noctalia-sync`, `noctaliaSync.flakeConfig`,
  `flakeDir`, `storeRoot`, la activation que volvía escribible `config.toml`
  y las unidades systemd user. `noctalia-capture` (read-only) exporta el
  merged y lo compara contra common+host; nunca escribe. Uso:
  `noctalia-capture` (diff) o `noctalia-capture --raw` (merged completo).
- **Home file (deltas intencionales respecto del baseline):**
  - `~/.config/niri/noctalia.kdl` deja de ser `home.file`: pasa a artefacto
    de Noctalia. La activation `ensureNoctaliaArtifact` lo crea vacío solo si
    falta y elimina el symlink legado.
  - Los otros 7 `.kdl` de niri pierden `force`; quedan read-only.
  - `~/.config/gtk-{3,4}.0/gtk.css` pasan a HM con
    `@import url("noctalia.css");`; Noctalia solo genera `noctalia.css`.
  - `~/.config/noctalia/host.toml` se agrega como home.file read-only.
- **Plantillas.** builtin: `gtk3, gtk4, niri, kitty, qt` (se quitó `starship`,
  que no existe). community desktop: `discord, vscode, sioyek, zathura` (se
  quitaron `opencode`, `obsidian`, `neovim` y `papirus-icons` por outputs
  muertos/rotos o conflicto de icon theme); notebook: `vscode, zathura`.
- **sioyek.** `prefs_user.config` declara `source ~/.config/sioyek/themes/noctalia.config`;
  el hook ya no intenta appendear (grep lo encuentra).
- **nvim.** Queda un solo generador: el user template `nvim-base16` →
  `~/.config/nvim/lua/noctalia.lua`. El community `neovim` quedó deshabilitado.
  Limitación documentada: `output_path` sigue siendo absoluto (`/home/necro/...`)
  porque Noctalia no expande `$XDG_CONFIG_HOME` en user templates; el home es
  idéntico en ambos hosts.
- **kitty.** El builtin sigue generando `themes/noctalia.conf`; su hook no
  escribe porque `kitty.conf` ya incluye el tema. Si el include faltara, la
  escritura sobre el symlink al store fallaría: no declarar un `kitty.conf`
  distinto sin el include.
- **Overlay heredado.** `settings.toml` puede conservar listas viejas de
  plantillas (p. ej. `starship`, `opencode`) y ganar sobre el común. Tras el
  primer switch, borrar las claves de plantillas del overlay (o el archivo
  entero) y validar con `noctalia-capture`; es parte del smoke T5.3.

`noctalia config validate` da "Config is valid" para ambas composiciones
(common+desktop y common+notebook).

## 8. Ricing (2026-12-20)

- **Starship:** user template `starship` (`config/templates/starship.toml`) →
  `/home/necro/.config/starship.toml`; genera el preset `bracketed-segments`
  completo (`format = "$all"`) con los colores ANSI del preset mapeados a
  `[palettes.noctalia]` (tokens Material del wallpaper). Sin hook: Starship
  relee el archivo en cada prompt.
- **btop:** feature `modules/features/btop` con `btop.conf` read-only y
  `color_theme = "noctalia"`; user template `btop` →
  `~/.config/btop/themes/noctalia.theme` + `SIGUSR2` si está abierto.
- **kitty:** pasa de builtin a user template (`templates/kitty.conf`) porque el
  builtin 5.8.0 hace `touch` sobre `kitty.conf` read-only y falla. Se limpió
  `applied_builtin_ids` en `state.toml` para no repetir el undo hook fallido.
- **Qt:** `qt.platformTheme.name = "qtct"`; `qt5ct.conf`/`qt6ct.conf` (HM)
  usan `Fusion`, `custom_palette = true`, `color_scheme_path` a los
  `colors/noctalia.conf` que genera el builtin `qt`, e iconos `Papirus-Dark`.
  El plugin de qt6ct registra las claves `["qt6ct","qt5ct"]`, por lo que
  `QT_QPA_PLATFORMTHEME=qt5ct` aplica a Qt5 y Qt6. Requiere re-login para que
  la sesión de niri herede la variable nueva.
- **Fuente/iconos:** `Inter` para UI (fontconfig HM + GTK + Qt + Noctalia),
  `JetBrainsMono Nerd Font Mono` para monoespaciado, `Papirus-Dark` en GTK/Qt.
- **Neovim:** `mini.statusline` con layout compacto y acento de modo;
  `toggleterm` flotante centrado al 82%×76%, borde redondeado del tema,
  winbar y `<leader>th`; `render-markdown` con headings full-width, viñetas
  finas, tablas redondeadas y citas/separadores explícitos.

### Firefox / Pywalfox (2026-12-20)

- Template community `pywalfox` habilitado en `hosts/desktop.toml` y
  `hosts/notebook.toml`: escribe `~/.cache/wal/colors.json` con tokens de la
  paleta del wallpaper y dispara el `post_action = "firefox-theme"` de
  Noctalia (host nativo; no requiere `python-pywalfox`).
- Requiere la extensión **Pywalfox** en Firefox (`pywalfox@frewacom.org`,
  https://addons.mozilla.org/firefox/addon/pywalfox/). En el primer apply
  Noctalia instala `~/.mozilla/native-messaging-hosts/pywalfox.json`; reiniciar
  Firefox una vez después de instalar la extensión. Luego
  `noctalia firefox-theme update` empuja los colores a los perfiles abiertos.
- El perfil activo es `4xm81sjl.default`; el hardening de `firefox.nix` no se
  toca. Los sitios web siguen con Dark Reader; Pywalfox tiñe chrome, pestañas,
  menús, nueva pestaña y PDF viewer.

### Papirus Icons (2026-12-24)

- Re-habilita el template community `papirus-icons` en `hosts/desktop.toml` y
  `hosts/notebook.toml` (T3.6 lo había quitado por el choque con el icon theme
  de HM; ver D18). El template aplica la paleta a los iconos de carpeta de
  `~/.local/share/icons/Papirus{,-Dark,-Light}` y fija por gsettings el
  `icon-theme` (`Papirus-Dark` o `Papirus-Light` según la luminancia del
  surface).
- Causa de "las carpetas no cambian": el template estaba deshabilitado y los
  symlinks de `folder.svg` quedaron congelados en el último color aplicado
  (`black`, 13-dic). Tras re-habilitarlo y hacer `hm-switch`, la paleta actual
  (`source_color #917257`) mapea a `brown` y los symlinks `22/24/32/48/64`
  apuntan a `folder-brown.svg`; `state.toml` lista `papirus-icons` en
  `applied_community_ids`. La caché `icon-theme.cache` no se regenera porque
  `gtk-update-icon-cache` no está en el PATH de Noctalia (no afecta el mapeo
  nombre→archivo).
