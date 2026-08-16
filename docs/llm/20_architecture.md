---
id: architecture
kind: spec
touches: components/, modules/, services/, utils/, plugin/src/, shell.qml
---

# Architecture

Layered architecture: C++ plugin at the bottom, QML modules at the top,
services and components in between.

See also: [30_plugin.md](30_plugin.md) · [40_config.md](40_config.md) ·
[50_services.md](50_services.md) · [10_scope.md](10_scope.md).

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
│  Organized into: controls/, containers/, effects/,       │
│  filedialog/, images/, misc/, widgets/.                  │
├─────────────────────────────────────────────────────────┤
│  services/                                               │
│  QML singletons. Bridge system APIs to QML.              │
│  State + data + business logic live here.                │
├─────────────────────────────────────────────────────────┤
│  utils/                                                  │
│  Cross-cutting helpers: paths, search, icons, strings.   │
├─────────────────────────────────────────────────────────┤
│  plugin/src/  (C++ → QML types)                          │
│  Performance-critical: audio, config, shaders, image      │
│  analysis. Exposed as Caelestia.* QML namespaces.        │
└─────────────────────────────────────────────────────────┘
```

## Entry point: `shell.qml`

```qml
// shell.qml
ShellRoot {
    Background {}        // Wallpaper + visualiser + desktop clock
    Drawers {}           // Layout orchestrator: bar, sidebar, OSD, etc.
    AreaPicker {}        // Screen region picker (screenshots)
    Lock { id: lock }    // Lock screen
    ConfigToasts {}      // Toasts on config load/save/fail
    Shortcuts {}         // Global keyboard shortcuts
    BatteryMonitor {}    // Low battery warnings
    IdleMonitors { lock: lock }  // Idle → lock/screen-off/suspend
}
```

## Key modules

| Module | Path | What it provides |
|--------|------|-------------------|
| Bar | `modules/bar/` | Per-screen status bar with workspaces, tray, clock, status icons, popouts |
| Dashboard | `modules/dashboard/` | Overlay panel: user info, media, resources, weather, calendar |
| Launcher | `modules/launcher/` | App launcher with fuzzy search, actions, file browser, wallpaper picker |
| Lock | `modules/lock/` | Lock screen with PAM auth, media, notifications, weather |
| Control Center | `modules/controlcenter/` | Settings GUI: appearance, audio, network, bluetooth, notifications, etc. |
| Notifications | `modules/notifications/` | Popup notifications |
| Sidebar | `modules/sidebar/` | Notification history sidebar |
| OSD | `modules/osd/` | On-screen display for volume/brightness changes |
| Session | `modules/session/` | Power dialog (shutdown, reboot, logout, hibernate) |
| Utilities | `modules/utilities/` | Quick toggles panel (wifi, bluetooth, mic, game mode, DND, VPN) |
| Drawers | `modules/drawers/` | Layout orchestrator: manages screen regions and panel placement |
| Background | `modules/background/` | Wallpaper, audio visualiser, desktop clock |
| Area Picker | `modules/areapicker/` | Screen region selection |
| Window Info | `modules/windowinfo/` | Window preview/details |

## Data flow patterns

1. **System → Service → Module**: C++ types and external processes feed QML
   singletons in `services/`, which expose properties and signals consumed by
   `modules/`. Example: `CavaProvider` (C++) → `Audio.qml` → bar visualiser.

2. **Config → everywhere**: `GlobalConfig` (C++ singleton) reads
   `shell.json`, exposes typed sub-objects. Every module reads config
   properties directly. Changes trigger auto-save.

3. **Service → Service**: Some services depend on others.
   `Network.qml` delegates to `Nmcli.qml`. `Colours.qml` uses
   `ImageAnalyser` from C++.

4. **Module ↔ Module**: Modules communicate via shared state in
   `services/Visibilities.qml` (panel visibility) and IPC commands
   (registered in `Shortcuts.qml`).

## Key patterns

### Singleton services
All `services/*.qml` use `pragma Singleton` (except `NotifData.qml` which is
a per-notification data wrapper). They are registered via `qmldir` files and
imported by modules.

### Drawer visibility system
`services/Visibilities.qml` maps each Hyprland monitor to a
`DrawerVisibilities` object (`components/DrawerVisibilities.qml`) tracking
which panels are visible. The `modules/drawers/` module reads this to show/hide
panels.

### Popout system
Bar entries can have popouts (expanded detail panels). Popout state is managed
in `modules/bar/popouts/PopoutState.qml` and controlled via
`bar.popouts.*` config options.

### Config-driven behaviour
Most UI behaviour is configurable. When adding a new option:
1. Add a C++ config property in the relevant `*config.hpp` under `plugin/src/Caelestia/Config/`.
2. Use the `CONFIG_PROPERTY` or `CONFIG_SUBOBJECT` macro.
3. The property appears in QML as `GlobalConfig.<section>.<property>`.
4. Document it in the README example config.

### Animation system
`components/Anim.qml` provides a declarative animation API. Recent refactor
(see git: "use new anim type prop", "use new AnchorAnim component") moved to
type-based animation shorthands. `components/AnchorAnim.qml` handles
anchor-property animations. Both use config-driven durations via
`GlobalConfig.appearance.anim`.
