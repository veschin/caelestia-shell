---
id: handoff
kind: guide
---

# Handoff

## State

- **Branch**: `caelestia-v2.3-port`, pushed to `origin` (tracking set on
  2026-12-03). Everything agents touched is committed; whatever `git status`
  still lists is work in progress from the owner's own sessions.
- **Build system**: CMake + Ninja over four modules -
  `extras;plugin;shell;m3shapes` ([60_build.md](60_build.md)). The plugin
  registers eight QML modules: `Caelestia` and seven `Caelestia.*`.
- **Docs**: seven specs plus `41_config_reference.md`, the index, `90_lessons.md`,
  one devlog entry and this handoff. Every spec was re-checked against the code
  on 2026-12-03 (three independent read-only passes, corrections applied).
- **Tests**: `bash tests/usage-limits.test.sh` covers the AI usage-limit
  helpers in `assets/` offline (fake `pi` and `curl`, sandboxed `HOME`). There
  are no QML or C++ tests; CI checks format and lint only.
- **Local widgets** (not upstream): the bar's AI limits popout
  (`modules/bar/popouts/AIPopout.qml`), fed by `assets/omp-usage-refresh.sh`,
  `assets/omp-usage-limits.sh` and `assets/deepseek-limits.sh` into
  `~/.cache/<service>-limits.json`; plus the VPN and Web3 bar widgets.

## Verified configuration facts

- `shell.json` is never created by the shell; defaults are compiled into the
  config classes.
- Unknown keys are preserved on save and reported on every successful load, so
  a stale key keeps an "Unknown option" toast alive until it is deleted by hand.
- Reads use the attached `Config` (per screen); writes (Nexus pages, `VPN.qml`)
  always target the `GlobalConfig` singleton. The screen is bound once per
  window on `contentItem.Config.screen`.
- Per-monitor token files only affect `sizes.*`; the `appearance.*` token groups
  bind to the global token instance.
- `appearance.fontSize` tokens have no consumer.
- `appearance.font.family.*`, `appearance.font.size` and `bar.status` no longer
  exist (2.2 shapes). The user's `~/.config/caelestia/shell.json` was migrated to
  the current shape on 2026-09-19 (backup:
  `shell.json.bak-20260919-1410-prefont`): `appearance.font` now holds per-style
  `family` objects and the bar toggles became `bar.statusIcons` entries. The
  probe reports no unknown keys for the file, and live A/B tests over `grim`
  confirm the shell applies edits to `appearance.font` and to list-backed
  options within seconds, without a restart.

## AI limits pipeline - facts worth keeping

- `omp >= 19.4.1` reports no usage for a provider whose request key comes from
  `models.yml` (`UsageService.#collectUsageRequests` skips it), so `zai` and
  `opencode-go` never appear in `omp usage`. `assets/omp-usage-limits.sh` reads
  their public quota endpoints directly, with the key `omp token <provider>`
  resolves for inference.
- A cache file is served as last-known-good for at most `USAGE_CACHE_MAX_AGE`
  seconds (default 1800) after its last good write; after that the helper
  overwrites it with `{error, service}`, so a dead source shows an error row
  instead of stale numbers followed by "soon".
- The popout component exists only while it is open (`modules/bar/popouts/
  Content.qml` loads it on demand): caches refresh on open and every 5 minutes
  while open, never in the background.
- **Alibaba Token Plan** needs a browser Cookie stored with the key. omp logs
  `QwenCloud session response invalid` for the stored one, so the row shows
  "no usage report" until `omp /login alibaba-token-plan` is repeated.
- **DeepSeek** answers `is_available: false` at zero balance; the row then
  shows the balance (`$0.00`) with a full gauge.
- The limit scripts are installed with the shell (`install(PROGRAMS ...)` in
  `CMakeLists.txt`) and invoked as `${Quickshell.shellDir}/assets/...`.

## Negatives

- The lint script reports 72 pre-existing convention violations; CI's `qmllint`
  job and the convention script are not clean.
- `.github/workflows/lint.yml:41` still excludes the deleted
  `modules/controlcenter/` path.
- The launcher file browser logs `Binding loop detected for property "values"`
  in `FileBrowserGrid.qml:24` and `FileBrowserList.qml:19` whenever a filter is
  typed, plus `Tokens.padding accessed without a screen set on FileContextMenu`.
  Root cause of the first is known: `FileBrowser.queryFiles()` writes
  `FileBrowser._cachedFinder` while the model's `values` binding reads it. The
  second is a popup that never inherits a screen.
- `modules/bar/popouts/Web3Popout.qml:126` watches a hard-coded
  `/home/veschin/work/web3/progress.json` that does not exist; the widget (local,
  not upstream) logs a `FileView` warning and renders nothing.
- `utils/SysInfo.qml:22` calls `Quickshell.env("SHELL").split("/")`; a shell
  started from an environment without an exported `SHELL` throws there. The
  session's own instance has `SHELL` set and is unaffected.
- `modules/lock/weather/BriefInfo.qml` keeps the last fractional font size in
  the tree (`headline.large * 1.5`), against the size rule documented in
  `components/MaterialIcon.qml`. Changing it moves the lock screen weather
  between 48 pt and 32 or 64 pt, so it is the owner's call.
- `~/.config/hypr/scripts/claude-limits.sh` (and a copy under `scripts/backup/`)
  still writes `~/.cache/claude-limits.json`, which nothing has read since the
  Claude widget was removed.

## Next

- **Path A - fix the remaining launcher warnings (~1h)**: move the fzf finder
  cache out of the reactive property in `modules/launcher/services/FileBrowser.qml`
  and give `FileContextMenu` a screen (or read its tokens from an item-scoped
  parent). Verify by typing a filter and checking `qs log`.
- **Path B - owner actions (no code)**: repeat `omp /login alibaba-token-plan`
  with a fresh `home.qwencloud.com` Cookie; decide the lock screen weather
  size; delete the orphaned `claude-limits.sh` producer.
- **Path C - docs v3 migration (~1h)**: the doc set is still the pre-v3 layout
  (`10_scope.md` etc., no `written`/`updated` frontmatter, link-only
  `validate.sh`). Migrating to the PRD / ROADMAP / TODO + specs layout needs user
  approval, because it restructures files the root `AGENTS.md` points at.
- **Path D - clear the CI backlog (~1h)**: refresh `lint.yml`'s exclude list and
  work through the 72 convention violations, or decide they are acceptable.

## Read order

1. This file
2. [devlog/01_config-research.md](devlog/01_config-research.md) - what the last
   session measured and changed
3. [90_lessons.md](90_lessons.md) - the config-advice rule
4. [10_scope.md](10_scope.md) - boundaries
5. [20_architecture.md](20_architecture.md) - layers and data flow
6. The spec for the area at hand; [40_config.md](40_config.md) and
   [41_config_reference.md](41_config_reference.md) before any config work

## Smoke test

```sh
cmake -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DCMAKE_INSTALL_PREFIX=/
cmake --build build
python scripts/qml-lint-conventions.py
bash tests/usage-limits.test.sh
cd docs/llm && ./validate.sh   # expect "OK: N links valid across M docs"
```

Runtime check of a config change, without touching the live files:

```sh
mkdir -p /tmp/qs-probe/caelestia && cp ~/.config/caelestia/shell.json /tmp/qs-probe/caelestia/
# /tmp/qs-probe/shell.qml subscribes to GlobalConfig.unknownOption and prints each key
XDG_CONFIG_HOME=/tmp/qs-probe qs -p /tmp/qs-probe
```

The probe overrides only `XDG_CONFIG_HOME`, and its `shell.qml` imports nothing
from `services/`. A probe that loads the real services under a `HOME` without
`cli.json` recolours every open terminal - read the 2026-12-03 entry in
[90_lessons.md](90_lessons.md) before writing one.

Read the running instance's log with `qs log -c caelestia`. Plain
`qs -c caelestia` starts a second shell instead of reading the log, which
produces warnings that belong to the duplicate, not to the session.

## Agent errors

The configuration diagnosis of 2026-09-19 started from the stale
`40_config.md` and produced advice thinner than the question required. The rule
written down in [90_lessons.md](90_lessons.md): read the macros in
`plugin/src/Caelestia/Config/`, never infer a key name from a component's read
site.

The spec re-check of 2026-12-03 found 46 statements that had drifted from the
code in two and a half months, each one cheap to verify with a grep. A
spec sentence about a mechanism carries a `file:line` citation or is a
hypothesis; when the citation's lines no longer say that, fix the sentence.
