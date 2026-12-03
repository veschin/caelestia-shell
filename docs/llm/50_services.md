---
id: services
kind: spec
touches: services/
---

# QML Services


Since the 2.3 port, several former QML services moved into C++ singletons under
`Caelestia.Services` ([30_plugin.md](30_plugin.md)); both layers are listed below.

See also: [20_architecture.md](20_architecture.md) · [40_config.md](40_config.md).

## Inventory

| Service | Provides | Consumed by |
|---------|----------|-------------|
| `Audio.qml` | PipeWire sinks, sources, streams, volume, mute, CAVA data and beat tracking (C++ `CavaProvider`, `AudioCollector`, `AudioProvider`) | OSD, bar audio popout, background visualiser, Nexus audio page |
| `Colours.qml` | Material 3 palette and scheme, transparency handling, wallpaper luminance via the C++ `ImageAnalyser`; reads `${XDG_STATE_HOME}/caelestia/scheme.json` | Components (`StyledRect`, `MaterialIcon`, text), every module |
| `Hypr.qml` | Hyprland state and IPC: toplevels, workspaces, monitors, keyboard layout, caps/num lock, dispatch helpers; uses C++ `HyprExtras` and `HyprDevices` | Bar, window info, drawers, dashboard |
| `NetworkUsage.qml` | `/proc/net/dev` throughput, totals and sparkline data (C++ `CircularBuffer`) | Dashboard performance network card |
| `Nmcli.qml` | NetworkManager wrapper (1780 lines): scanning, connect/disconnect, saved connections, ethernet details, IPv4 get/set, sysfs link speed | Bar status icons, dashboard, Nexus network page |
| `NotifData.qml` | Data wrapper for one notification (not a singleton) | `Notifs.qml` |
| `Notifs.qml` | Notification server, popup list, DND, persistence (capped at 250 stored), fullscreen suppression, actions; `IpcHandler` | Notifications module, sidebar, lock screen |
| `Players.qml` | MPRIS players, active player selection, configured aliases, YouTube art fallback; `IpcHandler` | Dashboard media, bar, OSD |
| `Screens.qml` | Screens enabled by per-monitor config: `Quickshell.screens.filter(s => GlobalConfig.forScreen(s.name).enabled)` | Drawers, bar, every panel |
| `Time.qml` | `SystemClock` wrapper with 12/24-hour formatting from config | Bar clock, dashboard, lock screen |
| `VPN.qml` | Multi-provider VPN: WireGuard, WARP, NetBird, Tailscale and custom providers; persists provider and selection through `GlobalConfig.utilities.vpn` | Utilities toggle, Nexus VPN section |
| `Weather.qml` | Open-Meteo forecast and Nominatim/Open-Meteo geocoding via the C++ `Requests` | Dashboard weather, lock screen weather |



| Type | Provides |
|------|----------|
| `SessionManager` | Session and power actions (lock, suspend, power off) |
| `Service`, `ServiceRef`, `TickingService` | Ref-counted service lifecycle with an optional periodic tick |

## Adding a new service

1. Create `services/<Name>.qml` with `pragma Singleton` and the Quickshell
   `Singleton` type as its root.
2. Import it as `qs.services`; there are **no `qmldir` files** in the QML tree -
   Quickshell resolves `qs.*` by directory convention.
4. Read configuration through the attached `Config` / `Tokens` properties so
   per-monitor overrides apply ([40_config.md](40_config.md)).
5. If a new piece of system state deserves C++ for performance, add it under
   `plugin/src/Caelestia/Services/` and register it in that module's
   `CMakeLists.txt`.
