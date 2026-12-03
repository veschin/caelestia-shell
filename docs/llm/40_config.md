---
id: config
kind: spec
touches: plugin/src/Caelestia/Config/
---

# Configuration System

Configuration is a tree of typed C++ objects under `plugin/src/Caelestia/Config/`,
serialized to JSON files under `~/.config/caelestia/`. The shell ships no default
file: options absent on the first load keep the defaults compiled into the
classes. QML never parses JSON; it reads typed properties.

See also: [41_config_reference.md](41_config_reference.md) (every key, type and
default) · [30_plugin.md](30_plugin.md) · [20_architecture.md](20_architecture.md).
User-facing examples live in the upstream README, section "Configuring".

## Two layers: user options and design tokens

| Layer | File | Holds |
|-------|------|-------|
| User options | `shell.json` (`GlobalConfig`) | Font families and sizes, scale multipliers, list entries (bar entries, status icons, quick toggles), behaviour flags |
| Design tokens | `shell-tokens.json` (`TokenConfig`) | Named rounding / spacing / padding sizes, animation curves and base durations, component sizes |

The layers meet in computed properties: a token base value multiplied by the
matching `appearance.*.scale` from `shell.json` (`appearanceconfig.cpp:32-142,
167-207`; `font.cpp:22-25,252-258`). QML reads the computed values through the
`Tokens` attached property, so components never see the arithmetic.

The colour scheme is **not** part of this schema. It lives in
`${XDG_STATE_HOME:-~/.local/state}/caelestia/scheme.json` (`utils/Paths.qml:16`,
`services/Colours.qml:117`) and is written by `caelestia-cli` and the wallpaper
tooling.

## File locations

| File | Contents |
|------|----------|
| `~/.config/caelestia/shell.json` | Global user config. Not created by the shell; created on the first save. |
| `~/.config/caelestia/shell-tokens.json` | Global token config. Same semantics; advanced users only. |
| `~/.config/caelestia/monitors/<screen>/shell.json` | Per-monitor overrides of user options. |
| `~/.config/caelestia/monitors/<screen>/shell-tokens.json` | Per-monitor overrides of tokens. |

Paths resolve through `QStandardPaths::GenericConfigLocation`, so
`XDG_CONFIG_HOME` is honoured (`config.cpp:18-20`, `tokens.cpp:12-14`,
`monitorconfigmanager.cpp:11-14`). `<screen>` is the Hyprland monitor connector
name, for example `DP-1`.

## Loading, validation and saving

- Loading runs synchronously in the constructor of the singleton or overlay;
  initial error and unknown-option signals are deferred by one event-loop tick
  so QML can connect, and `loaded` is emitted after every successful reload
  (`rootconfig.cpp:86-91,254-262`). A reload only assigns the keys present in
  the new file: a key deleted from the file keeps its previous in-memory value
  until the shell restarts.
- A key that matches a writable declared property is written into it; one that
  matches a read-only computed property (a derived rounding step, for example)
  is ignored without a report. A key that matches nothing is **kept verbatim**,
  re-written on save, and reported through `unknownOption(key, screen)` on
  every successful load (`configobject.cpp:23-72`;
  `rootconfig.cpp:240-258`). `modules/ConfigToasts.qml` turns each report into
  an "Unknown option in config" (or "token config") toast. Only a key that
  names a read-only property disappears without a trace; an unknown key is
  kept and reported, and it has no effect until it is corrected.
- Saving writes only keys that were loaded or explicitly set, plus the unknown
  keys; defaults are never dumped into the file (`configobject.cpp:82-135`).
  A file therefore stays minimal, and stale keys survive until deleted by hand.
- Automatic save: any property change outside a load -> 500 ms debounce ->
  indented JSON write, directories created on demand; nothing is saved after a
  failed load (`rootconfig.cpp:42,47-68,151-173`).
- External edit: the file and its nearest existing ancestor directory are
  watched; a change reloads after a 50 ms debounce, but only when the
  size/mtime signature differs, and every watcher event is ignored for 2 s
  after a save is scheduled (`rootconfig.cpp:66-76,125-173`).
- Parse failure: three retries 50 ms apart, then `loadFailed`, and saving is
  blocked until a load succeeds so a file that failed to parse is never
  overwritten (`rootconfig.cpp:115-121,175-222`).
- Root signals: `loaded`, `loadFailed`, `saved`, `saveFailed`, `unknownOption`,
  each carrying the screen name (empty string means the global file).

## QML access

Two paths exist, and choosing wrongly is the usual source of "config ignored"
reports:

| Access | Resolves to | Use for |
|--------|-------------|---------|
| `Config.<section>.<key>` (attached) | The screen's overlay config, falling back to the global singleton | Anything a panel or window renders |
| `GlobalConfig.<section>.<key>` (singleton) | The global file's instance | Settings UI writes, global-only options |
| `Tokens.<group>` (attached) | Computed tokens for the screen | Rounding, spacing, padding, fonts, sizes, animations, transparency |
| `GlobalConfig.forScreen(name)`, `TokenConfig.forScreen(name)`, `Tokens.forScreen(name)` | That screen's instance | Code without an item context |

`Tokens` sources differ per group (`tokensattached.cpp:81-140`): rounding,
spacing, padding and fonts come from the screen's appearance config; sizes come
from the screen's token config; animation and transparency are always global.

Both attachments propagate the screen down the attached-object tree
(`configattached.cpp:24-46`, `tokensattached.cpp:36-79`). Screen-aware windows
bind it on the window's content item as a live binding:

```qml
contentItem.Config.screen: screen.name
contentItem.Tokens.screen: screen.name
```

(`components/containers/StyledWindow.qml:13-14`; the same two lines appear in
`modules/lock/LockSurface.qml:19-20` and `modules/nexus/WindowFactory.qml:41-42`.)
Item descendants inherit it; detached objects do not (see below).

Reads and writes differ on purpose: reads through the attached `Config` follow
the window's screen, while writers - the Nexus settings pages and the couple of
services that persist state - always assign to the global singleton
(`GlobalConfig.<path> = value`), so a settings-page change lands in the global
`shell.json` (`modules/nexus/pages/panels/taskbar/BarStatusIcons.qml:50-53`,
`services/VPN.qml:175-176`).

When a value is read
after the object completed without a screen ever being set, the accessor logs
`Config.<section> accessed without a screen set on <class>` (or the `Tokens`
equivalent) and falls back to the global file. Objects that are not
`QQuickItem`s - dialogs, popups, plain `QtObject` helpers - are the usual cause,
because only items inherit a screen. Declaring the read inside a window-owned
item keeps it quiet; `modules/bar/popouts/Wrapper.qml` hands the detached `Nexus`
state object its screen explicitly (`nState.screen: root.screen`).

## Lists

`bar.entries`, `bar.statusIcons` and `utilities.quickToggles` are lists whose
elements are `{id, enabled}` objects with `id` as the identity key
(`configlist.hpp:143-160`). QML reads `Config.bar.statusIcons.values` and
mutates through `insert`, `remove`, `move`, `clear` and
`at(index).enabled` (`configlist.hpp:28-30,94,97`), which is what the settings UI
does (`modules/nexus/pages/panels/taskbar/BarStatusIcons.qml:50-53`). Only the ids
the consuming component knows produce a delegate, so an unknown id is invisible
rather than an error.

## Per-monitor overrides

- An overlay holds only the keys present in its own file; every other value is
  synced from the global instance and follows later global changes
  (`confignode.cpp:31-43`, `configobject.cpp:194-247`).
- Keys declared `CONFIG_GLOBAL_PROPERTY` are global-only: an overlay leaves
  them out when it is saved, and reading or writing one on an overlay logs a
  warning (`configobject.hpp:57-83`, `configobject.cpp:87-93`). The overlay
  loader still assigns such a key when its file contains one (after logging a
  warning), so a global-only key belongs in the global file only. The complete
  set is marked in [41_config_reference.md](41_config_reference.md).
- Overlay signals are re-emitted on the global singleton together with the
  screen name (`monitorconfigmanager.cpp:44-49,63-69`).
- Token overlays only affect `sizes.*`. The `appearance.*` token groups are bound
  to the global token instance (`config.cpp:97-107`, `tokensattached.cpp:81-84`),
  so a per-monitor `shell-tokens.json` that overrides `appearance.rounding` or
  `appearance.curves` changes nothing. Per-monitor `appearance.*.scale` and font
  styles in `shell.json` do apply, because `Tokens.*` resolves the screen's own
  appearance objects.

## Adding or changing an option

1. Add the property to the relevant `*config.hpp`; use `CONFIG_PROPERTY(Type,
   name, default)` for a leaf, a `ConfigObject` subclass plus `CONFIG_SUBOBJECT`
   for a group. The macros take no JSON key: the property name **is** the key.
2. Use `CONFIG_GLOBAL_PROPERTY` when the option must not vary per monitor, and
   `CONFIG_LIST`/`CONFIG_GLOBAL_LIST` for `{id, enabled}` lists.
3. Rebuild the plugin; the schema is compiled in, so a new key does not exist for
   QML until the build is installed.
4. Read it in QML as `Config.<section>.<key>` (`GlobalConfig` for writes from the
   settings UI).
5. Record the key in [41_config_reference.md](41_config_reference.md) and in the
   upstream README example config in the same change.

Adding a key is backward compatible. Renaming or removing one is not: existing
files keep the old key, which is preserved and reported as an unknown option, so
a migration note belongs in the release notes and in
[41_config_reference.md](41_config_reference.md).

## Troubleshooting

| Symptom | Cause | Action |
|---------|-------|--------|
| Toast "Unknown option in config: X" | `X` is not in the schema (often a pre-2.3 name) | Replace it with the current key from [41_config_reference.md](41_config_reference.md); the stale key stays in the file until deleted |
| Fonts, sizes or paddings unchanged | Keys written in the 2.2 shape, for example `appearance.font.family.sans` or `appearance.font.size.scale` | Use `appearance.font.<style>.family` and `appearance.font.scale` |
| Bar status icons unchanged | `bar.status.showAudio` and friends no longer exist | Edit `bar.statusIcons` entries, in the settings UI or in JSON |
| Warning "Reading global-only option ... on per-monitor overlay" | The key is global by design | Move it to the global file |
| Warning "Config.<section> accessed without a screen set on \<class\>" | The object never inherited a screen | Read config inside a window-owned item |
| Toast "Failed to parse config" | Invalid JSON; saving is blocked | Fix the syntax; the shell retries the load |
| Edits ignored | Within 2 s of a shell save, same size and mtime, or the load failed | Touch the file so the signature changes, then check for a parse toast |
| A gate that never works | The component reads a key the schema does not declare, so the value is `undefined` and the comparison passes | Compare the read against [41_config_reference.md](41_config_reference.md). The last instance in the tree - `Config.bar.status?.showVpn` in `modules/bar/components/StatusIcons.qml`, which kept the VPN icon permanently active - was replaced by an explicit `active: true` on 2026-09-19 |

## Verification

Statements above cite the sources they came from. The runtime behaviour was
checked on 2026-09-19 against a running shell:

- A probe config subscribed to `GlobalConfig.unknownOption` and loaded a copy of a
  real user file. It reported exactly the keys the schema does not declare
  (`appearance.font.family`, `appearance.font.size`, `bar.status`) and nothing
  else; the same probe reported no unknown keys for the file rewritten in the
  current shape.
- Edits reach the running shell without a restart. With the launcher open,
  `appearance.font.scale` 1 vs 1.7 changed 6.9 % of the pixels in the launcher
  panel (control run 0.8 %), switching all style families between two fonts
  changed 4 %, and `launcher.maxShown` 7 -> 3 dropped four rows immediately -
  measured over `grim` screenshots cropped to the panel.
- Per-monitor token limitations come from reading the binding calls, not from a
  runtime test.
