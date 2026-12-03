---
id: index
kind: index
---

# Caelestia Shell -- Operational Reference Graph

English only. Short, structured, cheap to load. Each entry declares `id` and `kind`.

## Entries

- [10_scope.md](10_scope.md) - scope guard: what this project IS and is NOT
  (read before adding new features or modules).
- [20_architecture.md](20_architecture.md) - layered architecture, data flow, key patterns
  (read before changing any code, to understand where it belongs).
- [30_plugin.md](30_plugin.md) - C++ QML plugin: namespaces, types, build dependencies
  (read before adding or modifying C++ types under `plugin/src/`).
- [40_config.md](40_config.md) - configuration system: file layout, typed property tree, QML access, per-monitor overrides
  (read before touching config files, adding options, or debugging "setting has no effect").
- [41_config_reference.md](41_config_reference.md) - every key of `shell.json` and `shell-tokens.json` with type, default and global-only marker
  (read before writing or migrating a config file).
- [50_services.md](50_services.md) - QML service singletons: what each service provides
  (read before consuming system data in QML or adding a new service).
- [60_build.md](60_build.md) - build system: CMake, Nix, packaging, CI
  (read before changing build configuration, adding dependencies, or cutting a release).
- [90_lessons.md](90_lessons.md) - rules born from measured failure; read before repeating a past mistake.
- [devlog/](devlog/) - per-session journal, append-only. Start with the newest entry.
- [handoff.md](handoff.md) - next-session action plan. Read first.

## Kinds

| Kind | Meaning |
|------|---------|
| `index` | this file |
| `spec` | interface, contract, domain rules -- read before changing related code |
| `guide` | synthesized how-to / recipe / the handoff |
| `lesson` | post-mortem; rules born from a specific failure |
| `log` | a devlog entry, dry facts about what happened |

## Update rule

Any change to a public contract (QML type API, config property, service signal,
module interface) updates the matching spec in the same commit. New bounded
contexts get a new `NN_*.md` spec, added to this index.

## Validation

`./validate.sh` checks every relative link resolves; exit 0 = clean.
