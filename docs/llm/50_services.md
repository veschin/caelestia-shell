---
id: services
kind: spec
touches: services/
---

# QML Services

`services/` holds 18 flat QML files. Seventeen are Quickshell singletons
(`pragma Singleton`; `Wallpapers.qml` has a `Searcher` root, the rest
`Singleton`); `NotifData.qml` is a per-notification data wrapper. They own
system bridges, application state and the business logic that modules consume.

Since the 2.3 port, several former QML services moved into C++ singletons under
`Caelestia.Services` ([30_plugin.md](30_plugin.md)); both layers are listed below.

See also: [20_architecture.md](20_architecture.md) · [40_config.md](40_config.md).

## Inventory

| Service | Provides | Consumed by |
|---------|----------|-------------|
| `Audio.qml` | PipeWire sinks, sources, streams, volume, mute, CAVA data and beat tracking (C++ `CavaProvider`, `AudioCollector`, `AudioProvider`) | OSD, bar audio popout, background visualiser, Nexus audio page |
| `Brightness.qml` | Per-monitor brightness: `brightnessctl`, DDC/CI via `ddcutil`, Apple Studio Display via `asdbctl`; `IpcHandler` for set/step | OSD, bar popout, its own `CustomShortcut`s |
| `Colours.qml` | Material 3 palette and scheme, transparency handling, wallpaper luminance via the C++ `ImageAnalyser`; reads `${XDG_STATE_HOME}/caelestia/scheme.json` | Components (`StyledRect`, `MaterialIcon`, text), every module |
| `GameMode.qml` | Hyprland game mode: disables animations, blur, gaps, shadows, sets `border_size 1`, `rounding 0`, `allow_tearing 1`; `IpcHandler` toggle | Utilities panel card |
| `Hypr.qml` | Hyprland state and IPC: toplevels, workspaces, monitors, keyboard layout, caps/num lock, dispatch helpers; uses C++ `HyprExtras` and `HyprDevices` | Bar, window info, drawers, dashboard |
| `IdleInhibitor.qml` | Wayland idle inhibit through Quickshell's `IdleInhibitor` on a transparent `PanelWindow`; `IpcHandler` | Utilities panel card |
| `NetworkUsage.qml` | `/proc/net/dev` throughput, totals and sparkline data (C++ `CircularBuffer`) | Dashboard performance network card |
| `Nmcli.qml` | NetworkManager wrapper (1780 lines): scanning, connect/disconnect, saved connections, ethernet details, IPv4 get/set, sysfs link speed | Bar status icons, dashboard, Nexus network page |
| `NotifData.qml` | Data wrapper for one notification (not a singleton) | `Notifs.qml` |
| `Notifs.qml` | Notification server, popup list, DND, persistence (capped at 250 stored), fullscreen suppression, actions; `IpcHandler` | Notifications module, sidebar, lock screen |
| `Players.qml` | MPRIS players, active player selection, configured aliases, YouTube art fallback; `IpcHandler` | Dashboard media, bar, OSD |
| `Recorder.qml` | Screen recording state (start/stop/pause) driving `caelestia record` and `gpu-screen-recorder` | Utilities panel card |
| `Screens.qml` | Screens enabled by per-monitor config: `Quickshell.screens.filter(s => GlobalConfig.forScreen(s.name).enabled)` | Drawers, bar, every panel |
| `ShellState.qml` | Per-screen UI state: one `components/ScreenState.qml` per screen (drawer visibility flags) exposed through `ShellState.forScreen(screen)` / `forActive()`, plus a component-reference registry (`ShellState.Components` / `ShellState.ComponentRef`) | Drawers, Shortcuts, bar, dashboard, launcher |
| `Time.qml` | `SystemClock` wrapper with 12/24-hour formatting from config | Bar clock, dashboard, lock screen |
| `VPN.qml` | Multi-provider VPN: WireGuard, WARP, NetBird, Tailscale and custom providers; persists provider and selection through `GlobalConfig.utilities.vpn` | Utilities toggle, Nexus VPN section |
| `Wallpapers.qml` | Wallpaper handling through the `caelestia` CLI: current path, listing, previews, scheme trigger. For portrait outputs `portraitCurrent` returns the paired image of `${Paths.state}/wallpaper/portrait.json` when its primary matches the current wallpaper | Launcher wallpaper picker, Nexus wallpaper page, background |
| `Weather.qml` | Open-Meteo forecast and Nominatim/Open-Meteo geocoding via the C++ `Requests` | Dashboard weather, lock screen weather |

## C++ service types

`plugin/src/Caelestia/Services/` exposes these to QML; some are singletons,
others plain or uncreatable types, and the audio collector stays native:

| Type | Provides |
|------|----------|
| `Cpu`, `Memory`, `Gpu`, `Storage` | Resource singletons for the dashboard performance cards; the entries `Storage` hands out are `DiskInfo` objects, uncreatable from QML |
| `sensorslib` | C++ namespace wrapping lm-sensors; not a QML type |
| `Lyrics`, `LyricCandidate` | Lyrics lookup singleton; results are values of the `lyricCandidate` value type, resolved through the `Auto`/`Local`/`LRCLIB`/`NetEase` backends |
| `SessionManager` | Session and power actions (lock, suspend, power off) |
| `Service`, `ServiceRef`, `TickingService` | Ref-counted service lifecycle with an optional periodic tick |
| `BeatTracker`, `CavaProvider` | Audio analysis feeding `Audio.qml`; their base `AudioProvider` and the native `AudioCollector` are not registered |

## Adding a new service

1. Create `services/<Name>.qml` with `pragma Singleton` and the Quickshell
   `Singleton` type as its root.
2. Import it as `qs.services`; there are **no `qmldir` files** in the QML tree -
   Quickshell resolves `qs.*` by directory convention.
3. Force the service to load at start-up in `modules/ServiceLoader.qml` only
   if its state must exist before the first consumer opens; other singletons
   load lazily.
4. Read configuration through the attached `Config` / `Tokens` properties so
   per-monitor overrides apply ([40_config.md](40_config.md)).
5. If a new piece of system state deserves C++ for performance, add it under
   `plugin/src/Caelestia/Services/` and register it in that module's
   `CMakeLists.txt`.
