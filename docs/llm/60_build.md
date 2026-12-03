---
id: build
kind: spec
touches: CMakeLists.txt, flake.nix, nix/, extras/, scripts/, .github/
---

# Build and Packaging

CMake-based build with four independently buildable modules, a Nix flake,
AUR distribution, and CI that builds the default modules under clazy and runs
`qmllint` over the QML tree.

See also: [30_plugin.md](30_plugin.md) · [10_scope.md](10_scope.md).

## CMake structure

Top-level `CMakeLists.txt` selects modules through the `ENABLE_MODULES` cache
variable (default: `extras;plugin;shell;m3shapes`, `CMakeLists.txt:39`):

| Module | Source | Output |
|--------|--------|--------|
| `extras` | `extras/version.cpp` | `version` CLI binary (name, version, git revision, distributor) |
| `plugin` | `plugin/src/` | Eight QML modules (`Caelestia` plus seven `Caelestia.*`), each with its own plugin library (`plugin/cmake/qml-module.cmake`) |
| `shell` | `components/`, `modules/`, `services/`, `utils/`, `assets/`, root `shell.qml` | Quickshell config installation, plus a generated `shell.qml` with `watchFiles` rewritten to `false` and `LICENSE` |
| `m3shapes` | fetched source | `M3Shapes` QML module (Nix derivation `caelestia-m3shapes`); `FetchContent` with a pinned revision (`CMakeLists.txt:84`) |

A build needs `VERSION` and `GIT_REVISION`; a non-git source tree must pass them
explicitly, otherwise configuration fails (`CMakeLists.txt:14-25`).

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
| `INSTALL_LIBDIR` | `${CMAKE_INSTALL_LIBDIR}/caelestia` | Install directory of the `version` binary |
| `INSTALL_QMLDIR` | `${CMAKE_INSTALL_LIBDIR}/qt6/qml` | QML plugin modules |
| `INSTALL_QSCONFDIR` | `${CMAKE_INSTALL_SYSCONFDIR}/xdg/quickshell/caelestia` | Quickshell config |

`INSTALL_LIBDIR` and `INSTALL_QMLDIR` follow the configured libdir, so a
multilib distribution ends up under `usr/lib64/...` unless the cache variables
are overridden; `INSTALL_QSCONFDIR` follows sysconfdir.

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
  # generates shell.json from settings; extraConfig wins, supplied lists replace the shell's defaults
  settings.bar.statusIcons = [
    { id = "lockStatus"; enabled = true; }
    { id = "network"; enabled = true; }
    { id = "bluetooth"; enabled = true; }
    { id = "battery"; enabled = false; }
  ];
  cli.enable = true;
};
```

Four derivations are built: `caelestia-extras`, `caelestia-qml-plugin`,
`caelestia-m3shapes` and the shell wrapper (`nix/default.nix:55-140`), all with
`clangStdenv`. Version is `1.0.0`, distributor `nix-flake`.

## CI

`.github/workflows/` holds six workflows:

| Workflow | Purpose |
|----------|---------|
| `check-format.yml` | `qmlformat` + `scripts/qml-lint-conventions.py` (job `check-qml`), `clang-format` (job `check-cpp`) |
| `lint.yml` | Builds the default module set under `clazy -Werror`, then runs `qmllint` over the QML tree |
| `build-nix.yml` | `nix build` on pushes to `main` (job `build`) |
| `release.yml` | Automated release on tag |
| `update-flake-inputs.yml` | Updates the flake lock, then runs a headless Sway smoke test |
| `update-image.yml` | Rebuilds the container image |

The `qmllint` file list in `lint.yml:41` still excludes the deleted
`modules/controlcenter/` path - harmless today, but the filter no longer matches
anything.

## Runtime dependencies

From the README and the Nix derivation (`nix/default.nix:40-52`):
`caelestia-cli`, `quickshell-git`, `ddcutil`, `brightnessctl`, `libcava`,
`networkmanager`, `lm-sensors`, `fish`, `aubio`, `libpipewire`,
`qt6-declarative`, `material-symbols`, `caskaydia-cove-nerd`, `swappy`,
`libqalculate`, `bash`, `wl-clipboard`, `hyprland`.

## Lint and format

- **C++ format**: `.clang-format` at repo root.
- **QML conventions**: `scripts/qml-lint-conventions.py` (section order, import
  order, blank lines). It reports pre-existing violations; the current tree is
  not clean.
- **QML/C++ static analysis**: `qmllint` and a clazy build in `lint.yml`.
- No QML or C++ unit tests exist. `tests/usage-limits.test.sh` tests the AI
  usage-limit helpers in `assets/` offline and is not wired into CI.
