# Caelestia Shell

A Wayland desktop shell built on Quickshell (Qt6/QML) for the Hyprland compositor.
Part of the [Caelestia dotfiles ecosystem](https://github.com/caelestia-dots).

## Session start

Read `docs/llm/handoff.md` first. It contains the current state, what does not
exist yet, and concrete next options.

## Reference docs (load on demand)

All operational documentation lives in `docs/llm/`. Do not duplicate content
here; reference it.

- [docs/llm/10_scope.md](docs/llm/10_scope.md) - scope guard: what the project IS and is NOT
  (read before adding features or modules).
- [docs/llm/20_architecture.md](docs/llm/20_architecture.md) - layered architecture, data flow, key patterns
  (read before changing any code).
- [docs/llm/30_plugin.md](docs/llm/30_plugin.md) - C++ QML plugin: namespaces, types, build deps
  (read before modifying `plugin/src/`).
- [docs/llm/40_config.md](docs/llm/40_config.md) - config system: file layout, typed property tree, QML access, per-monitor overrides
  (read before touching config files or adding config options).
- [docs/llm/41_config_reference.md](docs/llm/41_config_reference.md) - every key of `shell.json` and `shell-tokens.json` with type, default and global-only marker
  (read before writing or migrating a config file).
- [docs/llm/50_services.md](docs/llm/50_services.md) - QML service singletons: what each service provides
  (read before consuming system data or adding services).
- [docs/llm/60_build.md](docs/llm/60_build.md) - build system: CMake, Nix, packaging, CI
  (read before changing build config or cutting releases).
- [docs/llm/90_lessons.md](docs/llm/90_lessons.md) - rules born from measured failure.
- [docs/llm/handoff.md](docs/llm/handoff.md) - next-session action plan. Read first.

## Build

```sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
cmake --build build
```

## Lint

```sh
python scripts/qml-lint-conventions.py
```

## Tests

```sh
bash tests/usage-limits.test.sh
```

Offline shell tests for the `assets/` usage-limit helpers only. No QML or C++
tests; CI checks format and lint only.
