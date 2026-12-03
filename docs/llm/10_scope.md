---
id: scope
kind: lesson
touches: ./
---

# Scope Guard

Caelestia Shell is a **Wayland desktop shell** built on Quickshell (Qt6/QML),
targeting the [Hyprland](https://hyprland.org) compositor exclusively. It is
the shell component of the [Caelestia dotfiles ecosystem](https://github.com/caelestia-dots).

See also: [20_architecture.md](20_architecture.md) · [60_build.md](60_build.md).

## What this project IS

- A single-process QML application providing: status bar, dashboard, app
  launcher, lock screen, notification system, settings app (Nexus), OSD, session
  dialog, sidebar, utilities panel, window info.
- A C++ QML plugin (`Caelestia.*` namespaces) for performance-critical code:
  audio processing, image analysis, config persistence, blob rendering, custom
  shaders.
- A Nix-flake-packaged desktop application with AUR distribution and Home
  Manager integration.
- Tightly coupled to Hyprland IPC for window management, workspaces, and
  keyboard state.
- Tightly coupled to `caelestia-cli` for wallpaper and colour scheme
  management.

## What this project is NOT

- **Not a generic Wayland shell.** Hyprland-specific IPC calls exist in
  `services/Hypr.qml` and `plugin/src/Caelestia/Internal/hyprextras.*`. Porting
  to another compositor would require replacing these.
- **Not a standalone desktop environment.** It depends on external tools:
  NetworkManager, PipeWire, UPower, `brightnessctl`, `ddcutil`,
  `caelestia-cli`, `app2unit`, `swappy`, `libqalculate`. Authentication and
  idle detection come from Quickshell's own service modules (PAM for the lock
  screen); session power actions talk to logind directly from the C++
  `SessionManager`.
- **Not a widget toolkit.** `components/` are project-internal primitives, not
  a published library.
- **Not a test-suite project.** There is no QML or C++ unit-test suite. CI
  builds under `clazy -Werror`, runs `qmllint` over the QML tree
  (`.github/workflows/lint.yml`), and checks formatting and conventions with
  `qmlformat`, `scripts/qml-lint-conventions.py` and `clang-format`
  (`.github/workflows/check-format.yml`). Apart from the offline shell tests
  for the `assets/` usage-limit helpers, verification of behaviour is manual:
  build + run + visual inspection.

## Hard boundaries

1. **Hyprland dependency** -- `services/Hypr.qml` uses Hyprland's IPC protocol.
   Swapping compositor means rewriting this service and
   `plugin/src/Caelestia/Internal/hyprextras.*`.
2. **Quickshell dependency** -- the app is a Quickshell config. The entire
   window lifecycle, IPC bridge, and module loading depend on Quickshell APIs.
3. **Material You theming** -- `services/Colours.qml` loads the colour scheme
   the `caelestia` CLI writes to `${XDG_STATE_HOME}/caelestia/scheme.json` and
   takes wallpaper luminance from the C++ `Caelestia.ImageAnalyser`. This is a
   deep integration, not a surface theming layer.
4. **JSON config** -- user configuration is `~/.config/caelestia/shell.json`.
   The C++ `GlobalConfig` system reads/writes this. Adding options requires
   changes in both C++ config classes and QML consumers.

## Scope-drift risks

- **Adding non-Hyprland compositor support** -- would require abstracting the
  Hyprland IPC layer. Current architecture has no abstraction for this.
- **Adding a test framework** -- only the offline shell harness in `tests/`
  exists; nothing covers QML. The QML nature makes unit testing difficult;
  integration testing would need a running Quickshell instance with mocked
  services.
- **Extracting components/ into a shared library** -- the components use
  project-specific services and config singletons. Extraction would require
  dependency inversion that does not exist.
