---
id: architecture
kind: spec
touches: components/, modules/, services/, utils/, plugin/src/, shell.qml
---

# Architecture

Layered architecture: C++ plugin at the bottom, QML modules at the top,
services and components in between.

See also: [30_plugin.md](30_plugin.md) · [40_config.md](40_config.md) ·
[41_config_reference.md](41_config_reference.md) · [50_services.md](50_services.md) ·
[10_scope.md](10_scope.md).

## Layers (bottom to top)

```
┌─────────────────────────────────────────────────────────┐
│  shell.qml                                               │
│  Entry point. Instantiates root modules.                 │
├─────────────────────────────────────────────────────────┤
│  modules/                                                │
│  Complete UI features. Each is a panel/window/overlay.   │
│  Consume services + components.                          │
├─────────────────────────────────────────────────────────┤
│  components/                                             │
│  Reusable QML primitives. No business logic.             │
│  Organized into: containers/, controls/, effects/,       │
│  filedialog/, images/, misc/, widgets/; shared           │
│  primitives (Anim, AnchorAnim, StyledRect, StateLayer,   │
│  CAnim, AnimLoader, Logo) sit at the top level.          │
├─────────────────────────────────────────────────────────┤
│  services/                                               │
│  QML singletons. Bridge system APIs to QML.              │
│  State + data + business logic live here.                │
├─────────────────────────────────────────────────────────┤
│  utils/                                                  │
│  Cross-cutting helpers: paths, search (fzf), icons,      │
│  strings, images, system info, network connection state. │
├─────────────────────────────────────────────────────────┤
│  plugin/src/  (C++ -> QML types)                          │
│  Performance-critical: audio, config, shaders, image     │
│  analysis, app database, toasts, system usage.           │
│  Exposed as Caelestia.* QML namespaces.                  │
└─────────────────────────────────────────────────────────┘
```

## Entry point: `shell.qml`

```qml
ShellRoot {
    id: root

    settings.watchFiles: true

    Binding {
        target: ShellState
        property: "shellRoot"
        value: root
    }

    GSFLoader {}        // Google Sans Flex font asset
    ServiceLoader {}    // starts the service singletons

    Background {}       // Wallpaper + visualiser + desktop clock
    Drawers {}          // Layout orchestrator: bar, sidebar, OSD, etc.
    AreaPicker {}       // Screen region picker (screenshots)
    Lock { id: lock }   // Lock screen

    ConfigToasts {}     // Toasts on config load/save/fail
    Shortcuts {}        // Global keyboard shortcuts
    BatteryMonitor {}   // Low battery warnings
    IdleMonitors { lock: lock }  // Idle -> lock/screen-off/suspend
}
```

`settings.watchFiles: true` is what makes edits to the QML tree reload the
running shell.

## Key modules

| Module | Path | What it provides |
|--------|------|-------------------|
| Bar | `modules/bar/` | Per-screen status bar with workspaces, tray, clock, status icons, popouts |
| Dashboard | `modules/dashboard/` | Overlay panel: user info, media, resources, weather, calendar |
| Launcher | `modules/launcher/` | App launcher with fuzzy search, actions, file browser, wallpaper picker |
| Lock | `modules/lock/` | Lock screen with PAM auth, media, notifications, weather |
| Nexus | `modules/nexus/` | Settings app: page registry plus pages for apps, audio, bluetooth, language and region, network, panels, services, wallpaper and style, about. Opens in its own window or inside a bar popout. Writes go to `GlobalConfig` |
| Notifications | `modules/notifications/` | Popup notifications |
| Sidebar | `modules/sidebar/` | Notification history sidebar |
| OSD | `modules/osd/` | On-screen display for volume/brightness changes |
| Session | `modules/session/` | Power dialog (shutdown, reboot, logout, hibernate) |
| Utilities | `modules/utilities/` | Quick toggles panel (wifi, bluetooth, mic, game mode, DND, VPN, cards, toasts) |
| Drawers | `modules/drawers/` | Layout orchestrator: manages screen regions and panel placement |
| Background | `modules/background/` | Wallpaper, audio visualiser, desktop clock |
| Area Picker | `modules/areapicker/` | Screen region selection |
| Window Info | `modules/windowinfo/` | Window preview/details, sizes from `sizes.winfo.*` |
| Loaders | `modules/GSFLoader.qml`, `modules/ServiceLoader.qml` | Font asset loading; service start-up |

## Data flow patterns

1. **System -> Service -> Module**: C++ types and external processes feed QML
   singletons in `services/`, which expose properties and signals consumed by
   `modules/`. Example: `CavaProvider` (C++) -> `Audio.qml` -> the *background*
   visualiser (`modules/background/Visualiser.qml`, driven by
   `background.visualiser` config).

2. **Config -> everywhere**: two JSON files hold the typed config tree -
   `shell.json` (`GlobalConfig`) and `shell-tokens.json` (`TokenConfig`).
   A window binds the attached `Config.screen` and `Tokens.screen` of its
   content item to its screen's name, and the components inside read through
   them. Only `Tokens.sizes` comes from the per-monitor token file; token
   transparency, animation curves and global-only config keys stay global.
   Writers (the Nexus pages, `services/VPN.qml`)
   assign to the global singleton; auto-save then writes the file. Full rules:
   [40_config.md](40_config.md), key reference:
   [41_config_reference.md](41_config_reference.md).

3. **Service -> Service**: Some services depend on others. Network state comes
   from `Nmcli.qml`; `VPN.qml` is a separate provider service with its own
   `connected` / `active` API rather than a mirror of `Nmcli`. `Colours.qml`
   uses the C++ `ImageAnalyser` for wallpaper luminance.

4. **Module ↔ Module**: Modules communicate through shared state in
   `services/ShellState.qml` (per-screen `ScreenState` objects) and through IPC
   handlers: eight live in services (Audio, Brightness, GameMode, Hypr,
   IdleInhibitor, Notifs, Players, Wallpapers), five in modules (`drawers`,
   `nexus` and `toaster` in `Shortcuts.qml`, `lock` in the lock screen,
   `picker` in the area picker).

## Key patterns

### Singleton services
All `services/*.qml` declare `pragma Singleton` (`NotifData.qml` is the
exception: a per-notification data wrapper). Quickshell resolves them by
directory convention - there are no `qmldir` files in the QML tree; only the
C++ plugin registers a module, via `qt_add_qml_module`
(`plugin/cmake/qml-module.cmake`).

### Screen and panel state
`services/ShellState.qml` holds one `components/ScreenState.qml` object per
screen (a `PersistentProperties` instance carrying the drawer visibility flags),
created by a `Variants` over `Screens.screens`; `ShellState.forScreen(screen)`
returns the existing instance or `null`.
`modules/drawers/` reads it to show and hide panels
(`modules/drawers/ContentWindow.qml`, `Interactions.qml`, `Panels.qml`). This
replaced the older `Visibilities`/`DrawerVisibilities` pair.

### Popout system
Bar entries can have popouts (expanded detail panels). Popout state is managed
in `modules/bar/popouts/PopoutState.qml`, the popouts themselves in
`modules/bar/popouts/`, and the `bar.popouts.*` flags decide whether the
status-icon, tray and active-window entries expand.

### Config-driven behaviour
Most UI behaviour is configurable. When adding a new option:
1. Add a C++ config property in the relevant `*config.hpp` under `plugin/src/Caelestia/Config/`.
2. Use `CONFIG_PROPERTY`, `CONFIG_SUBOBJECT`, `CONFIG_LIST`, or the
   `*_GLOBAL_*` variants when the option must not vary per monitor.
3. Rebuild the plugin; the property appears in QML as `Config.<section>.<property>`
   (screen-aware read) and `GlobalConfig.<section>.<property>` (global write).
4. Record the key in [41_config_reference.md](41_config_reference.md).

### Animation system
`components/Anim.qml` provides a declarative animation API; `CAnim.qml` and
`AnimLoader.qml` cover per-child and loaded-component cases, and
`components/AnchorAnim.qml` handles anchor-property animations. All of them take
durations from configuration, which are token values scaled by
`appearance.anim.durations.scale`.
