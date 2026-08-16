---
id: plugin
kind: spec
touches: plugin/src/
---

# C++ QML Plugin

The `plugin/` directory contains C++ code compiled into a QML plugin that
registers types under `Caelestia.*` namespaces. Performance-critical and
system-level code lives here; everything else is QML.

See also: [40_config.md](40_config.md) · [50_services.md](50_services.md) ·
[60_build.md](60_build.md).

## Namespace hierarchy

### `Caelestia` (root)

| Type | Source | Purpose |
|------|--------|---------|
| `CUtils` | `cutils.hpp/cpp` | Screenshot QQuickItem, copy/delete files, URI handling |
| `Qalculator` | `qalculator.hpp/cpp` | Async math expression evaluation via libqalculate |
| `AppDb` | `appdb.hpp/cpp` | Application database with frequency tracking + favourites |
| `AppEntry` | `appdb.hpp/cpp` | Single app entry wrapping a DesktopEntry |
| `Requests` | `requests.hpp/cpp` | HTTP GET with callbacks, cookie management |
| `Toaster` | `toaster.hpp/cpp` | Toast notification queue (Info/Success/Warning/Error) |
| `Toast` | `toaster.hpp/cpp` | Single toast with lock/unlock mechanism |
| `ImageAnalyser` | `imageanalyser.hpp/cpp` | Async dominant colour + luminance extraction (Material You) |

### `Caelestia.Config`

| Type | Source | Purpose |
|------|--------|---------|
| `GlobalConfig` | `config.hpp/cpp` | Root config singleton, 16 sub-objects, JSON persistence |
| `RootConfig` | `rootconfig.hpp/cpp` | Base class: file-backed config with QFileSystemWatcher |
| `ConfigObject` | `configobject.hpp/cpp` | Base with `CONFIG_PROPERTY` / `CONFIG_SUBOBJECT` macros |
| `ConfigAttached` | `configattached.hpp/cpp` | Attached property for QML config binding |
| `Tokens` | `tokens.hpp/cpp` | Material You design token values |
| `TokensAttached` | `tokensattached.hpp/cpp` | Attached property for token binding |
| Per-section configs | `*config.hpp` | `AppearanceConfig`, `BarConfig`, `DashboardConfig`, etc. (16 total) |
| `MonitorConfigManager` | `monitorconfigmanager.hpp/cpp` | Per-monitor config override files |

### `Caelestia.Blobs`

Custom-shaped rectangles rendered via GLSL shaders.

| Type | Source | Purpose |
|------|--------|---------|
| `BlobShape` | `blobshape.hpp/cpp` | Custom QQuickItem for blob/squircle shapes |
| `BlobRect` | `blobrect.hpp/cpp` | Blob-shaped rectangle |
| `BlobInvertedRect` | `blobinvertedrect.hpp/cpp` | Inverted blob rectangle |
| `BlobGroup` | `blobgroup.hpp/cpp` | Grouped blob shapes |
| `BlobMaterial` | `blobmaterial.hpp/cpp` | Custom shader material |
| Shaders | `shaders/blob.frag`, `blob.vert` | GLSL shader source |

### `Caelestia.Components`

| Type | Source | Purpose |
|------|--------|---------|
| `LazyListView` | `lazylistview.hpp/cpp` | Performance-optimized list view with lazy loading |

### `Caelestia.Internal`

Internal types not intended for direct QML use (consumed by services).

| Type | Source | Purpose |
|------|--------|---------|
| `ArcGauge` | `arcgauge.hpp/cpp` | Arc gauge QQuickItem |
| `CachingImageManager` | `cachingimagemanager.hpp/cpp` | Disk-cached image download/management |
| `CircularBuffer` | `circularbuffer.hpp/cpp` | Fixed-size ring buffer for time-series data |
| `CircularIndicatorManager` | `circularindicatormanager.hpp/cpp` | Manages circular progress indicators |
| `HyprDevices` | `hyprdevices.hpp/cpp` | Hyprland keyboard/mouse device enumeration |
| `HyprExtras` | `hyprextras.hpp/cpp` | Hyprland IPC extras (dispatch, keyword, applyOptions) |
| `LogindManager` | `logindmanager.hpp/cpp` | systemd-logind idle/seat management via DBus |
| `SparklineItem` | `sparklineitem.hpp/cpp` | Sparkline chart QQuickItem |
| `VisualiserBars` | `visualiserbars.hpp/cpp` | Audio visualiser bar renderer |

### `Caelestia.Models`

| Type | Source | Purpose |
|------|--------|---------|
| `FileSystemModel` | `filesystemmodel.hpp/cpp` | File system directory model for launcher file browser |

### `Caelestia.Services`

| Type | Source | Purpose |
|------|--------|---------|
| `Service` | `service.hpp/cpp` | Ref-counted service base class (start/stop lifecycle) |
| `ServiceRef` | `serviceref.hpp/cpp` | QML-friendly reference to a Service |
| `BeatTracker` | `beattracker.hpp/cpp` | Audio beat detection via aubio |
| `AudioCollector` | `audiocollector.hpp/cpp` | PipeWire audio stream data collection |
| `AudioProvider` | `audioprovider.hpp/cpp` | Audio data provider for visualisation |
| `CavaProvider` | `cavaprovider.hpp/cpp` | CAVA audio visualiser data via libcava |

## Build dependencies

From `plugin/CMakeLists.txt`:
- Qt 6.9+ (Core, Qml, Gui, Quick, QuickControls2, Concurrent, Sql, Network, DBus, ShaderTools)
- libqalculate, libpipewire-0.3, aubio, libcava (or cava), fftw

## Conventions

- All types use `Q_INVOKABLE` for QML-callable methods.
- Signals are used for async results (no QML promises).
- Config types use `CONFIG_PROPERTY(type, name, key, default)` macro for
  declarative property definition with JSON key mapping.
- Services (`Caelestia.Services`) use ref-counting via `ServiceRef` for
  lifecycle management.
