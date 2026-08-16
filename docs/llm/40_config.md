---
id: config
kind: spec
touches: plugin/src/Caelestia/Config/
---

# Configuration System

User-facing configuration lives in JSON files, managed by a C++ type hierarchy
that provides typed, reactive properties to QML.

See also: [30_plugin.md](30_plugin.md) · [20_architecture.md](20_architecture.md) ·
[50_services.md](50_services.md).

## File locations

| File | Purpose |
|------|---------|
| `~/.config/caelestia/shell.json` | Global user config. Created manually by the user. |
| `~/.config/caelestia/monitors/<screen>/shell.json` | Per-monitor overrides. Overrides specific keys from global config. |
| `~/.config/caelestia/shell-tokens.json` | Internal design tokens (rounding, spacing, font size, animation). Advanced users only. |
| `~/.config/caelestia/monitors/<screen>/shell-tokens.json` | Per-monitor token overrides. |

## C++ type hierarchy

```
RootConfig (file-backed, QFileSystemWatcher)
  └── GlobalConfig (singleton, registered to QML)
        ├── AppearanceConfig
        │     ├── AnimConfig
        │     ├── FontConfig
        │     ├── PaddingConfig
        │     ├── RoundingConfig
        │     ├── SpacingConfig
        │     └── TransparencyConfig
        ├── BackgroundConfig
        ├── BarConfig
        ├── BorderConfig
        ├── ControlCenterConfig
        ├── DashboardConfig
        ├── GeneralConfig
        │     ├── AppsConfig
        │     ├── BatteryConfig
        │     └── IdleConfig
        ├── LauncherConfig
        ├── LockConfig
        ├── NotifsConfig
        ├── OsdConfig
        ├── ServiceConfig
        ├── SessionConfig
        ├── SidebarConfig
        ├── UserPaths
        ├── UtilitiesConfig
        └── WinfoConfig
```

## Key base classes

- **`RootConfig`**: Reads/writes JSON file. Has `QFileSystemWatcher` for
  external changes. Provides `reload()`, `save()`, `autoSave` property.
  Emits `configLoaded` signal.

- **`ConfigObject`**: Base for sub-objects. Provides:
  - `CONFIG_PROPERTY(type, name, jsonKey, defaultValue)` macro -- declares a
    QProperty with getter, setter, and JSON read/write.
  - `CONFIG_SUBOBJECT(Type, name)` macro -- declares a nested config sub-object.
  - Automatic JSON serialization/deserialization.

- **`MonitorConfigManager`**: Manages per-monitor override files. Merges
  monitor-specific JSON on top of global config.

## QML access pattern

```qml
import Caelestia.Config

// Direct property access
GlobalConfig.bar.persistent      // bool
GlobalConfig.appearance.anim.durations.scale  // real

// Attached property pattern (for tokens)
Item {
    Tokensattached.iconSize: 24
}
```

## Adding a new config option

1. Find the relevant `*config.hpp` in `plugin/src/Caelestia/Config/`.
2. Add `CONFIG_PROPERTY(Type, name, "jsonKey", defaultValue)` inside the
   class declaration.
3. If a new sub-section is needed, create a new `ConfigObject` subclass and
   add it via `CONFIG_SUBOBJECT`.
4. Rebuild the plugin.
5. The property is immediately available in QML as
   `GlobalConfig.<section>.<name>`.
6. Add the option to the README example config.

## Per-monitor override semantics

- Options set in `monitors/<screen>/shell.json` override the global value.
- Not all options respect per-monitor overrides (see README for the full list
  of ignored options). This is controlled in C++ -- each config section
  independently decides whether to read from monitor config.

## Auto-save and reload

- `RootConfig` watches the JSON file via `QFileSystemWatcher`.
- External edits (e.g., manual JSON editing) trigger a reload.
- QML property changes trigger auto-save if enabled.
- `ConfigToasts.qml` (in `modules/`) shows toasts on config load/save/fail events.
