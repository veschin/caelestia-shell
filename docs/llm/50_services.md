---
id: services
kind: spec
touches: services/
---

# QML Service Singletons

`services/` contains QML singletons that bridge system APIs and business logic
to the UI layer. Each is `pragma Singleton` unless noted.

See also: [30_plugin.md](30_plugin.md) · [20_architecture.md](20_architecture.md).

## Service inventory

### Audio -- `services/Audio.qml`
- **Source**: PipeWire via C++ `CavaProvider`, `AudioCollector`, `AudioProvider`
- **Provides**: Audio sinks/sources/streams, volume, mute, CAVA visualisation data, beat tracking
- **Consumed by**: Bar audio popout, control center audio pane, background visualiser, OSD

### Brightness -- `services/Brightness.qml`
- **Source**: `brightnessctl`, DDC/CI for external monitors
- **Provides**: Per-monitor brightness, keyboard backlight, brightness increment from config
- **Consumed by**: Bar battery popout, OSD, control center

### Colours -- `services/Colours.qml`
- **Source**: C++ `ImageAnalyser` (dominant colour from wallpaper), static colour maps
- **Provides**: Material You colour palette, light/dark mode, scheme management, transparency levels, wallpaper luminance
- **Consumed by**: Nearly every visual component (theming backbone)
- **Key signal**: `coloursChanged` -- emitted when the entire palette regenerates

### GameMode -- `services/GameMode.qml`
- **Source**: Hyprland IPC via `HyprExtras`
- **Provides**: Toggle that disables animations, blur, gaps, shadows in Hyprland
- **Consumed by**: Utilities quick toggles

### Hypr -- `services/Hypr.qml`
- **Source**: Hyprland IPC (Unix socket), C++ `HyprExtras`, `HyprDevices`
- **Provides**: Toplevels, workspaces, monitors, active keyboard layout, caps/num lock, dispatch commands
- **Consumed by**: Bar workspaces, bar active window, window info module, many modules indirectly
- **Note**: Hyprland-specific. Porting to another compositor starts here.

### IdleInhibitor -- `services/IdleInhibitor.qml`
- **Source**: Wayland idle inhibitor protocol
- **Provides**: Persistent idle inhibition state
- **Consumed by**: Utilities idle inhibit card

### LyricsService -- `services/LyricsService.qml`
- **Source**: Local LRC files (via `utils/scripts/lrcparser.js`), NetEase Music API
- **Provides**: Synchronized lyrics for current track, lyrics source selection
- **Consumed by**: Dashboard lyrics view

### Network -- `services/Network.qml`
- **Source**: Delegates to `Nmcli.qml` for all operations
- **Provides**: WiFi access points, connection/disconnection, saved connections, ethernet status
- **Consumed by**: Bar network popout, control center network pane, utilities wifi toggle

### NetworkUsage -- `services/NetworkUsage.qml`
- **Source**: C++ `CircularBuffer` for history
- **Provides**: Download/upload speed, totals, sparkline history data
- **Consumed by**: Control center (if applicable)

### Nmcli -- `services/Nmcli.qml` (1371 lines)
- **Source**: `nmcli` CLI tool
- **Provides**: Low-level NetworkManager operations: device scanning, WiFi connect/disconnect, saved connections, ethernet status
- **Consumed by**: `Network.qml` exclusively (internal implementation detail)
- **Note**: Largest service file. Contains all nmcli command construction and output parsing.

### NotifData -- `services/NotifData.qml` (NOT a singleton)
- **Source**: Quickshell notification API
- **Provides**: Per-notification data wrapper: popup state, closed state, time, actions, persistence
- **Instantiated by**: `Notifs.qml` for each notification

### Notifs -- `services/Notifs.qml`
- **Source**: Quickshell notification daemon
- **Provides**: Notification list, popup display, DND mode, persistence to disk, fullscreen-aware suppression
- **Consumed by**: Notifications module, sidebar, lock screen

### Players -- `services/Players.qml`
- **Source**: MPRIS DBus
- **Provides**: Active player selection, player aliases, track metadata (title, artist, art URL with YouTube thumbnail fallback)
- **Consumed by**: Dashboard media, bar status, lock screen media, lyrics sync

### Recorder -- `services/Recorder.qml`
- **Source**: External recording process
- **Provides**: Screen recording start/stop/pause state machine with persistent state
- **Consumed by**: Utilities recording cards

### Screens -- `services/Screens.qml`
- **Source**: Quickshell screen list, filtered by `bar.excludedScreens` config
- **Provides**: List of enabled screens
- **Consumed by**: Bar wrapper, drawers, all per-screen modules

### SystemUsage -- `services/SystemUsage.qml`
- **Source**: `df`, `free`, `sensors`, `nvidia-smi`/`rocm-smi` via external processes
- **Provides**: CPU name/percent/temp, GPU name/percent/temp (auto-detect NVIDIA/AMD), RAM, storage disks, swap
- **Consumed by**: Dashboard performance tab, lock screen resources

### Time -- `services/Time.qml`
- **Source**: Qt `SystemClock`
- **Provides**: Current time, 12/24-hour format from config
- **Consumed by**: Bar clock, dashboard, lock screen

### Visibilities -- `services/Visibilities.qml`
- **Source**: Hyprland monitor list
- **Provides**: Per-monitor `DrawerVisibilities` registry
- **Consumed by**: Drawers module, bar, sidebar, any panel that needs visibility state

### VPN -- `services/VPN.qml`
- **Source**: `nmcli` for WireGuard, custom providers via config
- **Provides**: VPN connect/disconnect, status monitoring, multiple provider configs
- **Consumed by**: Bar VPN status popout, utilities VPN toggle, control center VPN pane

### Wallpapers -- `services/Wallpapers.qml`
- **Source**: `caelestia` CLI tool, file system
- **Provides**: Current wallpaper path, preview, wallpaper list, colour scheme triggering
- **Consumed by**: Launcher wallpaper list, background wallpaper renderer

### Weather -- `services/Weather.qml`
- **Source**: Open-Meteo API via C++ `Requests`
- **Provides**: Current conditions, forecast, hourly forecast, city name from coordinates
- **Consumed by**: Dashboard weather tab, lock screen weather

## Adding a new service

1. Create `services/<Name>.qml` with `pragma Singleton`.
2. Create `services/qmldir` entry (or verify existing `qmldir` includes it).
3. Use `Singleton` type in `qmldir`.
4. Import in consuming modules: `import "..."` path depends on Quickshell config.
5. If the service wraps a C++ type from the plugin, ensure the C++ type is
   registered in `plugin/src/`.
