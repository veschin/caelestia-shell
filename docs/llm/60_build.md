---
id: build
kind: spec
touches: CMakeLists.txt, flake.nix, nix/, extras/, scripts/, .github/
---

# Build and Packaging

CMake-based build with three independently buildable modules, Nix flake
packaging, and AUR distribution.

See also: [30_plugin.md](30_plugin.md) · [10_scope.md](10_scope.md).

## CMake structure

Top-level `CMakeLists.txt` controls three modules via `ENABLE_MODULES` cache
variable (default: `extras;plugin;shell`):

| Module | Source | Output |
|--------|--------|--------|
| `extras` | `extras/version.cpp` | `version` CLI binary (prints name, version, git revision, distributor) |
| `plugin` | `plugin/src/` | C++ QML plugin (`libcaelestia-qml-plugin.so`) |
| `shell` | `components/`, `modules/`, `services/`, `utils/`, `assets/`, `shell.qml` | Quickshell config installation |

### Build commands

```sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
cmake --build build
sudo cmake --install build
```

### Compiler flags

C++20 with strict warnings: `-Wall -Wextra -Wpedantic -Wshadow -Wconversion
-Wold-style-cast -Wnull-dereference -Wdouble-promotion -Wformat=2
-Wfloat-equal -Woverloaded-virtual -Wsign-conversion -Wredundant-decls
-Wswitch -Wunreachable-code`. Clang adds `-Wunused-lambda-capture`.

### Install locations

| CMake variable | Default | Purpose |
|----------------|---------|---------|
| `INSTALL_LIBDIR` | `usr/lib/caelestia` | Libraries (beat detector) |
| `INSTALL_QMLDIR` | `usr/lib/qt6/qml` | QML plugin |
| `INSTALL_QSCONFDIR` | `etc/xdg/quickshell/caelestia` | Quickshell config |

## Nix

`flake.nix` provides:

| Output | Description |
|--------|-------------|
| `packages.<sys>.default` | `caelestia-shell` (without CLI) |
| `packages.<sys>.with-cli` | Shell + `caelestia-cli` |
| `packages.<sys>.debug` | Debug build |
| `devShells.<sys>.default` | Dev environment with clazy, fonts |
| `homeManagerModules.default` | `programs.caelestia` Home Manager module |

### Nix build

```sh
nix build                    # default package
nix build .#with-cli         # with CLI
nix develop                  # dev shell
```

### Home Manager module

```nix
programs.caelestia = {
  enable = true;
  systemd.enable = true;
  settings.bar.status.showBattery = false;
  cli.enable = true;
};
```

Builds three separate derivations: `caelestia-extras`, `caelestia-qml-plugin`,
`caelestia-shell` (wraps Quickshell). Uses `clangStdenv`.

## CI

`.github/workflows/`:

| Workflow | Purpose |
|----------|---------|
| `check-format.yml` | `clang-format` for C++, QML format check |
| `lint.yml` | `scripts/qml-lint-conventions.py` for QML lint |
| `release.yml` | Automated release on tag |
| `update-flake-inputs.yml` | Auto-update flake lock file |
| `update-image.yml` | Auto-update container/image |

## Runtime dependencies

From README and Nix derivation: `caelestia-cli`, `quickshell-git`, `ddcutil`,
`brightnessctl`, `app2unit`, `libcava`, `networkmanager`, `lm-sensors`,
`fish`, `aubio`, `libpipewire`, `qt6-declarative`, `material-symbols`,
`caskaydia-cove-nerd`, `swappy`, `libqalculate`, `bash`, `wl-clipboard`,
`hyprland`.

## Lint and format

- **C++ format**: `.clang-format` at repo root.
- **QML lint**: `scripts/qml-lint-conventions.py`.
- No automated tests. CI checks format and lint only.
