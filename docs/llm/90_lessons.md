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
