---
id: lessons
kind: lesson
---

# Lessons

## 2026-09-19 - Config advice given without the schema in hand

**What happened.** Startup warnings from the running shell were diagnosed from the
log, and the config problems behind them were reported: three keys of the user's
`shell.json` (`appearance.font.family`, `appearance.font.size`, `bar.status`) do
not exist in the 2.3 schema, so the shell ignores them and shows an "Unknown
option" toast. The migration sketch that followed was thin in exactly the places
it had to be exact, because it was built from `docs/llm/40_config.md`, which
documented a macro signature that does not exist -
`CONFIG_PROPERTY(type, name, jsonKey, defaultValue)` - and said nothing about the
token layer, the attached `Config` property or the unknown-key reporting path.

**Evidence.** Old `40_config.md` claimed the JSON key argument and an `autoSave`
property; `configobject.hpp:23-41` shows `CONFIG_PROPERTY(Type, name, default)`
and no key argument. The schema probe (a QML config subscribing to
`GlobalConfig.unknownOption`, run against a copy of the user's file under a
sandboxed `XDG_CONFIG_HOME`) reported exactly the three keys above; the same
probe reported none after the file was rewritten in the current shape.

**Rules.**

1. The macros in `plugin/src/Caelestia/Config/` **are** the schema. Read them
   before advising on or editing a config file, and check the key against
   [41_config_reference.md](41_config_reference.md).
2. Never infer a key from a component's read site. Reading a key the schema does
   not declare is legal QML and yields `undefined`, so a gate built on it never
   fires - `Config.bar.status?.showVpn` in `modules/bar/components/StatusIcons.qml`
   was the live example until it became an explicit `active: true`.
3. A documentation claim about a mechanism is verifiable with a single grep. Write
   the citation next to the claim or leave the claim out.

## 2026-09-19 - `qs -c <config>` starts a second shell

**What happened.** While triaging start-up warnings the running instance's log
was inspected with `qs -c caelestia`, which is not the log subcommand: it started
a second shell for the lifetime of the command. That instance could not register
the notification server (`Could not register notification server at
org.freedesktop.Notifications, presumably because one is already registered`) and
logged warnings the live instance never produces, including
`utils/SysInfo.qml[22:-1]: TypeError: Cannot call method 'split' of null`.

**Evidence.** `qs --help` lists `log` as a subcommand; the stray process appeared
in `pgrep -af "qs -c"` alongside the real one. The `SHELL` variable is not
exported in a non-login shell, so `Quickshell.env("SHELL").split("/")` in
`utils/SysInfo.qml:22` throws for any shell started from such an environment; the
user's own instance has `SHELL=/usr/bin/bash` and never hits it.

**Rules.**

1. Inspect logs with `qs log -c <config>`; `qs -c <config>` launches a duplicate.
2. Warnings that appear only in a hand-started instance are not user-facing until
   reproduced in the real one. Check the environment the session provides before
   reporting a start-up warning.

## 2026-12-03 - A probe with an empty HOME recoloured every open terminal

**What happened.** An isolated end-to-end check of `AIPopout` ran as `qs -p <tmp>`
from an agent shell whose `HOME` had been exported to a sandbox for an earlier
command and never restored. The probe symlinked the real `services/`, so
`services/Wallpapers.qml` loaded, found no wallpaper state under the sandbox and
took its `onLoadFailed` branch: `caelestia wallpaper -f <fallback>`. The CLI found
no `~/.config/caelestia/cli.json` there, so its `enableTerm` default (`true`; the
user's file says `false`) applied, and `caelestia/utils/theme.py::apply_terms()`
wrote the OSC 10/11/12/17 and OSC 4 palette of its default dark scheme into every
`/dev/pts/N`. Every terminal opened before that moment - including the session
that ran the probe - turned dark, and the running omp TUIs followed alacritty's
mode-2031 report.

**Evidence.** Windows opened after 10:55 stayed light while
`current-theme.toml`, `scheme.json` and the GTK settings were untouched; the real
`~/.local/state/caelestia/sequences.txt` was not rewritten, because the CLI wrote
its copy under the sandbox. OSC 104/110/111/112/117/119 resets written to the
three affected `/dev/pts/N` restored them; `touch` on `alacritty.toml` did not.

**Rules.**

1. Never `export HOME` or `PATH` in a persistent agent shell: the change leaks
   into every later call. Sandbox one command with `env HOME=... cmd` or a
   subshell.
2. Never run Quickshell services or the `caelestia` CLI under a `HOME` or
   `XDG_CONFIG_HOME` that lacks `~/.config/caelestia/cli.json`. A probe either
   copies that file along or does not load `services/Wallpapers.qml`.
3. After a probe that loaded real services, look at the open terminals before
   trusting its result.
