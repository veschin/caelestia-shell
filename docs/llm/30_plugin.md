---
id: plugin
kind: spec
touches: plugin/src/
---

# C++ QML Plugin

The `plugin/` directory compiles into eight QML modules, `Caelestia` and seven
`Caelestia.*` submodules. Performance-critical and system-level code lives
here; everything else is QML.

See also: [40_config.md](40_config.md) · [41_config_reference.md](41_config_reference.md) ·
[50_services.md](50_services.md) · [60_build.md](60_build.md).

## Modules and types

Eight modules are registered with `qt_add_qml_module`
(`plugin/cmake/qml-module.cmake`): `Caelestia`, `Caelestia.Config`,
`Caelestia.Blobs`, `Caelestia.Components`, `Caelestia.Images`,
`Caelestia.Internal`, `Caelestia.Models`, `Caelestia.Services`. Each has its own
plugin library and its own `CMakeLists.txt` under `plugin/src/Caelestia/`.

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
| `GlobalConfig` | `config.hpp/cpp` | Root config singleton: 16 section configs plus `paths`, with JSON persistence |
| `TokenConfig` | `tokens.hpp/cpp` | Design token singleton (the `shell-tokens.json` tree) |
| `RootConfig` | `rootconfig.hpp/cpp` | Base class: file backend, watcher, debounced save/reload |
| `ConfigObject` / `ConfigNode` | `configobject.hpp/cpp`, `confignode.hpp/cpp` | Node bases with the `CONFIG_PROPERTY` / `CONFIG_SUBOBJECT` macros |
| `ConfigList` / `EntryList` / `ListEntry` | `configlist.hpp/cpp` | Ordered lists of `{id, enabled}` elements, editable from QML |
| `Config` | `configattached.hpp/cpp` | Attached property giving screen-aware read access (`Config.<section>`) |
| `Tokens` | `tokensattached.hpp/cpp` | Attached property giving screen-aware computed tokens |
| `MonitorConfigManager` | `monitorconfigmanager.hpp/cpp` | Per-monitor overlay files |
| `FontStyle` / `FontTokens` / `FontBuilder`, `AnimTokens` | `font.hpp/cpp`, `fontbuilder.hpp/cpp`, `anim.hpp/cpp` | Computed font and animation values exposed to QML |
| Per-section configs | `*config.hpp` | `AppearanceConfig`, `BarConfig`, `DashboardConfig` and 13 more |

Mechanics, key names and per-monitor rules: [40_config.md](40_config.md) and
[41_config_reference.md](41_config_reference.md).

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
| `WavyLine` | `wavyline.hpp/cpp` | Animated wavy separator |
| `ButtonRow` | `buttonrow.hpp/cpp` | Horizontal button row; re-lays out neighbours as a button expands |

### `Caelestia.Images`

| Type | Source | Purpose |
|------|--------|---------|
| `IUtils` | `iutils.hpp/cpp` | QML singleton for image helper operations |
| `CachingImageProvider` | `cachingimageprovider.hpp/cpp` | `QQuickAsyncImageProvider` backed by the on-disk cache |
| `ImageCacher` | `imagecacher.hpp/cpp` | Disk cache of downloaded/processed images |

### `Caelestia.Internal`

Internal types consumed by services and modules.

| Type | Source | Purpose |
|------|--------|---------|
| `CircularBuffer` | `circularbuffer.hpp/cpp` | Fixed-size ring buffer for time-series data |
| `CircularIndicatorManager` | `circularindicatormanager.hpp/cpp` | Manages circular progress indicators |
| `LinearIndicatorManager` / `LinearIndicatorSegment` | `linearindicatormanager.hpp/cpp` | Linear progress indicator and its segments |
| `HyprDevices` | `hyprdevices.hpp/cpp` | Hyprland keyboard/mouse device enumeration |
| `HyprExtras` | `hyprextras.hpp/cpp` | Hyprland IPC extras (dispatch, keyword, applyOptions) |
| `SparklineItem` | `sparklineitem.hpp/cpp` | Sparkline chart QQuickItem |
| `VisualiserBars` | `visualiserbars.hpp/cpp` | Audio visualiser bar renderer |

### `Caelestia.Models`

| Type | Source | Purpose |
|------|--------|---------|
| `FileSystemModel` | `filesystemmodel.hpp/cpp` | File system directory model for the launcher file browser |

### `Caelestia.Services`

| Type | Source | Purpose |
|------|--------|---------|
| `Service` / `ServiceRef` / `TickingService` | `service.hpp/cpp`, `serviceref.hpp/cpp`, `tickingservice.hpp/cpp` | Ref-counted service base classes (start/stop lifecycle, periodic tick) |
| `Cpu`, `Gpu`, `Memory`, `Storage`, `DiskInfo` | `cpu.hpp`, `gpu.hpp`, `memory.hpp`, `storage.hpp`, `diskinfo.hpp` | System resource readings |
| `UsageFmt` | `usagefmt.hpp/cpp` | Formats usage values for display |
| `sensorslib` | `sensorslib.hpp/cpp` | C++ namespace wrapping lm-sensors (compiled against libsensors); not a QML type |
| `Lyrics`, `LyricCandidate` | `lyrics.hpp/cpp`, `lyriccandidate.hpp/cpp` | Lyrics lookup and results |
| `SessionManager` | `sessionmanager.hpp/cpp` | Session/power actions (lock, suspend, power off) |
| `BeatTracker` | `beattracker.hpp/cpp` | Audio beat detection via aubio |
| `AudioCollector` / `AudioProvider` | `audiocollector.hpp/cpp`, `audioprovider.hpp/cpp` | PipeWire stream data collection; C++ base of `BeatTracker` and `CavaProvider`, not registered to QML |
| `CavaProvider` | `cavaprovider.hpp/cpp` | CAVA audio visualiser data via libcava |

## Build dependencies

From `plugin/CMakeLists.txt`:
- Qt 6.9+ (`REQUIRES 6.9`): ShaderTools, Core, Qml, Gui, Quick, QuickControls2,
  Concurrent, Sql, Network, DBus
- libqalculate, libpipewire-0.3, aubio, libcava (or cava), libsensors
  (`cmake/sensorslib.cmake`)

## Conventions

- Types meant for QML declare `QML_ELEMENT` (singletons add `QML_SINGLETON`,
  config sub-objects use `QML_ANONYMOUS`, `LyricCandidate` is exposed as the
  value type `lyricCandidate`); several services are deliberately not
  registered and are consumed through their QML wrappers.
- Methods callable from QML are marked `Q_INVOKABLE`.
- Asynchronous results arrive through signals or `QJSValue` callbacks
  (`Requests.get`); there are no QML promises.
- Config types use the variadic macros `CONFIG_PROPERTY(Type, name, default)`,
  `CONFIG_SUBOBJECT`, `CONFIG_LIST` and their `_GLOBAL_` variants. There is no
  separate JSON key argument: the property name is the key.
- Services are reference counted through `ServiceRef`, which drives their
  start/stop lifecycle.
