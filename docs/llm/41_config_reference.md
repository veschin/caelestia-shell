---
id: config-reference
kind: spec
touches: plugin/src/Caelestia/Config/
---

# Config key reference

Every serialized key of `shell.json` and `shell-tokens.json`, extracted from the schema
macros in `plugin/src/Caelestia/Config/*.hpp` and cross-checked against the load, save and
per-monitor code paths. Mechanism and rules: [40_config.md](40_config.md). User-facing
examples: upstream README section "Configuring".

How to read the tables:

- **Default** is the value a fresh instance has when the key is absent from the file: the macro
  argument, or the constructor override for font styles (`appearanceconfig.hpp:208-237`). A
  reload does not restore it: a key deleted from the file keeps its last in-memory value.
- **global-only** marks `CONFIG_GLOBAL_PROPERTY` / `CONFIG_GLOBAL_LIST` keys. An overlay leaves
  them out when it is saved and warns when they are read or written there, but its loader still
  assigns a global-only key that its file contains, so keep them in the global file only
  (`configobject.cpp:31-62,87-93`, `configobject.hpp:57-83`).
- Lists hold `ListEntry` elements `{id, enabled}`; `id` is the identity key, so reordering keeps
  element state, while an edit that changes an element's field set can recreate it
  (`configlist.hpp:143-160`, `configlist.cpp:192-208,234-251`).
- Font size objects expand to five keys each: `appearance.font.<style>.<size>.family` (string,
  empty means the style's family), `.size` (int), `.weight` (int), `.italic` (bool) and `.vaxes`
  (object); their rows give the defaults in one cell. The style rows carry
  `appearance.font.<style>.family`.
- Nothing is written unless it was loaded or set: the shell never dumps defaults into the file
  (`configobject.cpp:82-135`).

## shell.json (GlobalConfig)

| Key | Type | Default | Notes |
|---|---|---|---|
| `enabled` | bool | true | - |
| `appearance` | AppearanceConfig | - | - |
| `appearance.deformScale` | qreal | 1 | - |
| `appearance.rounding` | AppearanceRounding | - | - |
| `appearance.rounding.scale` | qreal | 1 | - |
| `appearance.spacing` | AppearanceSpacing | - | - |
| `appearance.spacing.scale` | qreal | 1 | - |
| `appearance.padding` | AppearancePadding | - | - |
| `appearance.padding.scale` | qreal | 1 | - |
| `appearance.font` | AppearanceFont | - | - |
| `appearance.font.scale` | qreal | 1 | - |
| `appearance.font.headline` | FontStyleConfig | family=GoogleSansFlex | - |
| `appearance.font.headline.large` | FontConfig | size=32, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.headline.medium` | FontConfig | size=28, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.headline.small` | FontConfig | size=24, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.title` | FontStyleConfig | family=GoogleSansFlex | - |
| `appearance.font.title.large` | FontConfig | size=22, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.title.medium` | FontConfig | size=16, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.title.small` | FontConfig | size=14, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.body` | FontStyleConfig | family=GoogleSansFlex | - |
| `appearance.font.body.large` | FontConfig | size=16, weight=Normal, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.body.medium` | FontConfig | size=14, weight=Normal, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.body.small` | FontConfig | size=12, weight=Normal, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.label` | FontStyleConfig | family=GoogleSansFlex | - |
| `appearance.font.label.large` | FontConfig | size=14, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.label.medium` | FontConfig | size=12, weight=Medium, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.label.small` | FontConfig | size=11, weight=Normal, italic=false, vaxes={ROND: 25} | - |
| `appearance.font.mono` | FontStyleConfig | family=CaskaydiaCove NF | - |
| `appearance.font.mono.large` | FontConfig | size=16, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.mono.medium` | FontConfig | size=14, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.mono.small` | FontConfig | size=12, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.icon` | IconFontStyleConfig | family=Material Symbols Rounded | - |
| `appearance.font.icon.large` | FontConfig | size=24, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.icon.medium` | FontConfig | size=18, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.icon.small` | FontConfig | size=15, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.icon.extraLarge` | FontConfig | size=36, weight=Normal, italic=false, vaxes={} | - |
| `appearance.font.clock` | QString | "Rubik" | - |
| `appearance.font.workspaces` | QString | "Rubik" | - |
| `appearance.anim` | AppearanceAnim | - | - |
| `appearance.anim.durations` | AnimDurations | - | - |
| `appearance.anim.durations.scale` | qreal | 1 | global-only |
| `appearance.transparency` | AppearanceTransparency | - | - |
| `appearance.transparency.enabled` | bool | false | global-only |
| `appearance.transparency.base` | qreal | 0.85 | global-only |
| `appearance.transparency.layers` | qreal | 0.4 | global-only |
| `general` | GeneralConfig | - | - |
| `general.logo` | QString | - | global-only |
| `general.showOverFullscreen` | bool | false | - |
| `general.mediaGifSpeedAdjustment` | qreal | 300 | - |
| `general.sessionGifSpeed` | qreal | 0.7 | - |
| `general.apps` | GeneralApps | - | - |
| `general.apps.terminal` | QStringList | { "foot" } | global-only |
| `general.apps.audio` | QStringList | { "pwvucontrol" } | global-only |
| `general.apps.playback` | QStringList | { "mpv" } | global-only |
| `general.apps.explorer` | QStringList | { "thunar" } | global-only |
| `general.idle` | GeneralIdle | - | - |
| `general.idle.lockBeforeSleep` | bool | true | global-only |
| `general.idle.inhibitWhenAudio` | bool | true | global-only |
| `general.idle.inhibitWhenCharging` | bool | false | global-only |
| `general.idle.timeouts` | QVariantList | { vmap({ { "timeout", 180 }, { "idleAction", "lock" }, }), vmap({ {... | global-only |
| `general.battery` | GeneralBattery | - | - |
| `general.battery.warnLevels` | QVariantList | { vmap({ { "level", 20 }, { "title", "Low battery" }, { "message", ... | global-only |
| `general.battery.criticalLevel` | int | 3 | global-only |
| `background` | BackgroundConfig | - | - |
| `background.enabled` | bool | true | - |
| `background.wallpaperEnabled` | bool | true | - |
| `background.desktopClock` | DesktopClock | - | - |
| `background.desktopClock.enabled` | bool | false | - |
| `background.desktopClock.scale` | qreal | 1.0 | - |
| `background.desktopClock.position` | QString | "bottom-right" | - |
| `background.desktopClock.invertColors` | bool | false | - |
| `background.desktopClock.background` | DesktopClockBackground | - | - |
| `background.desktopClock.background.enabled` | bool | false | - |
| `background.desktopClock.background.opacity` | qreal | 0.7 | - |
| `background.desktopClock.background.blur` | bool | true | - |
| `background.desktopClock.shadow` | DesktopClockShadow | - | - |
| `background.desktopClock.shadow.enabled` | bool | true | - |
| `background.desktopClock.shadow.opacity` | qreal | 0.7 | - |
| `background.desktopClock.shadow.blur` | qreal | 0.4 | - |
| `background.visualiser` | BackgroundVisualiser | - | - |
| `background.visualiser.enabled` | bool | false | - |
| `background.visualiser.autoHide` | bool | true | - |
| `background.visualiser.blur` | bool | false | - |
| `background.visualiser.rounding` | qreal | 1 | - |
| `background.visualiser.spacing` | qreal | 1 | - |
| `bar` | BarConfig | - | - |
| `bar.persistent` | bool | true | - |
| `bar.showOnHover` | bool | true | - |
| `bar.dragThreshold` | int | 20 | - |
| `bar.scrollActions` | BarScrollActions | - | - |
| `bar.scrollActions.workspaces` | bool | true | - |
| `bar.scrollActions.volume` | bool | true | - |
| `bar.scrollActions.brightness` | bool | true | - |
| `bar.popouts` | BarPopouts | - | - |
| `bar.popouts.activeWindow` | bool | true | - |
| `bar.popouts.tray` | bool | true | - |
| `bar.popouts.statusIcons` | bool | true | - |
| `bar.workspaces` | BarWorkspaces | - | - |
| `bar.workspaces.shown` | int | 5 | - |
| `bar.workspaces.activeIndicator` | bool | true | - |
| `bar.workspaces.occupiedBg` | bool | false | - |
| `bar.workspaces.showWindows` | bool | true | - |
| `bar.workspaces.showWindowsOnSpecialWorkspaces` | bool | true | - |
| `bar.workspaces.maxWindowIcons` | int | 5 | - |
| `bar.workspaces.activeTrail` | bool | false | - |
| `bar.workspaces.perMonitorWorkspaces` | bool | true | global-only |
| `bar.workspaces.label` | QString | "  " | - |
| `bar.workspaces.occupiedLabel` | QString | "󰮯" | - |
| `bar.workspaces.activeLabel` | QString | "󰮯" | - |
| `bar.workspaces.capitalisation` | QString | "preserve" | - |
| `bar.workspaces.specialWorkspaceIcons` | QVariantList | - | global-only |
| `bar.workspaces.windowIcons` | QVariantList | one entry: `regex` "steam(_app_(default\|[0-9]+))?" maps to `icon` "sports_esports" | global-only |
| `bar.activeWindow` | BarActiveWindow | - | - |
| `bar.activeWindow.compact` | bool | false | - |
| `bar.activeWindow.inverted` | bool | false | - |
| `bar.activeWindow.showOnHover` | bool | true | - |
| `bar.tray` | BarTray | - | - |
| `bar.tray.background` | bool | false | - |
| `bar.tray.recolour` | bool | false | - |
| `bar.tray.compact` | bool | false | - |
| `bar.tray.iconSubs` | QVariantList | - | global-only |
| `bar.tray.hiddenIcons` | QStringList | - | global-only |
| `bar.clock` | BarClock | - | - |
| `bar.clock.background` | bool | false | - |
| `bar.clock.showDate` | bool | false | - |
| `bar.clock.showIcon` | bool | true | - |
| `bar.statusIcons` | `EntryList` of `ListEntry {id, enabled}` | - | - |
| `  ↳ id=lockStatus` | bool | enabled=true | - |
| `  ↳ id=audio` | bool | enabled=false | - |
| `  ↳ id=microphone` | bool | enabled=false | - |
| `  ↳ id=kbLayout` | bool | enabled=false | - |
| `  ↳ id=network` | bool | enabled=true | - |
| `  ↳ id=bluetooth` | bool | enabled=true | - |
| `  ↳ id=battery` | bool | enabled=true | - |
| `bar.entries` | `EntryList` of `ListEntry {id, enabled}` | - | - |
| `  ↳ id=logo` | bool | enabled=true | - |
| `  ↳ id=workspaces` | bool | enabled=true | - |
| `  ↳ id=spacer` | bool | enabled=true | - |
| `  ↳ id=activeWindow` | bool | enabled=true | - |
| `  ↳ id=spacer` | bool | enabled=true | - |
| `  ↳ id=tray` | bool | enabled=true | - |
| `  ↳ id=clock` | bool | enabled=true | - |
| `  ↳ id=statusIcons` | bool | enabled=true | - |
| `  ↳ id=power` | bool | enabled=true | - |
| `bar.excludedScreens` | QStringList | - | - |
| `border` | BorderConfig | - | - |
| `border.thickness` | int | 10 | - |
| `border.rounding` | int | 25 | - |
| `border.smoothing` | int | 20 | - |
| `dashboard` | DashboardConfig | - | - |
| `dashboard.enabled` | bool | true | - |
| `dashboard.showOnHover` | bool | true | - |
| `dashboard.showDashboard` | bool | true | - |
| `dashboard.showMedia` | bool | true | - |
| `dashboard.showPerformance` | bool | true | - |
| `dashboard.showWeather` | bool | true | - |
| `dashboard.mediaUpdateInterval` | int | 500 | global-only |
| `dashboard.resourceUpdateInterval` | int | 1000 | global-only |
| `dashboard.dragThreshold` | int | 50 | - |
| `dashboard.performance` | DashboardPerformance | - | - |
| `dashboard.performance.showBattery` | bool | true | - |
| `dashboard.performance.showGpu` | bool | true | - |
| `dashboard.performance.showCpu` | bool | true | - |
| `dashboard.performance.showMemory` | bool | true | - |
| `dashboard.performance.showStorage` | bool | true | - |
| `dashboard.performance.showNetwork` | bool | true | - |
| `launcher` | LauncherConfig | - | - |
| `launcher.enabled` | bool | true | - |
| `launcher.showOnHover` | bool | false | - |
| `launcher.maxShown` | int | 7 | - |
| `launcher.maxWallpapers` | int | 9 | - |
| `launcher.specialPrefix` | QString | "@" | global-only |
| `launcher.actionPrefix` | QString | ">" | global-only |
| `launcher.enableDangerousActions` | bool | false | global-only |
| `launcher.dragThreshold` | int | 50 | - |
| `launcher.vimKeybinds` | bool | false | global-only |
| `launcher.favouriteApps` | QStringList | - | global-only |
| `launcher.hiddenApps` | QStringList | - | global-only |
| `launcher.useFuzzy` | LauncherUseFuzzy | - | - |
| `launcher.useFuzzy.apps` | bool | false | global-only |
| `launcher.useFuzzy.actions` | bool | false | global-only |
| `launcher.useFuzzy.schemes` | bool | false | global-only |
| `launcher.useFuzzy.variants` | bool | false | global-only |
| `launcher.useFuzzy.wallpapers` | bool | false | global-only |
| `launcher.actions` | QVariantList | { vmap({ { "name", "Calculator" }, { "icon", "calculate" }, { "desc... | global-only |
| `lock` | LockConfig | - | - |
| `lock.enabled` | bool | true | - |
| `lock.useWallpaper` | bool | false | - |
| `lock.recolourLogo` | bool | true | - |
| `lock.enableFprint` | bool | true | global-only |
| `lock.maxFprintTries` | int | 3 | global-only |
| `lock.enableHowdy` | bool | true | global-only |
| `lock.maxHowdyTries` | int | 3 | global-only |
| `lock.triggerHowdyOnWake` | bool | true | global-only |
| `lock.hideNotifs` | bool | false | - |
| `nexus` | NexusConfig | - | - |
| `nexus.wallpapersPerRow` | int | 4 | - |
| `nexus.maxNetworksShown` | int | 5 | - |
| `nexus.networkRescanInterval` | int | 15000 | global-only |
| `notifs` | NotifsConfig | - | - |
| `notifs.expire` | bool | true | global-only |
| `notifs.fullscreen` | QString | "on" | global-only |
| `notifs.defaultExpireTimeout` | int | 5000 | global-only |
| `notifs.fullscreenExpireTimeout` | int | 2000 | global-only |
| `notifs.clearThreshold` | qreal | 0.3 | - |
| `notifs.expandThreshold` | int | 20 | - |
| `notifs.actionOnClick` | bool | false | global-only |
| `notifs.groupPreviewNum` | int | 3 | - |
| `notifs.openExpanded` | bool | false | - |
| `osd` | OsdConfig | - | - |
| `osd.enabled` | bool | true | - |
| `osd.hideDelay` | int | 2000 | - |
| `osd.enableBrightness` | bool | true | - |
| `osd.enableMicrophone` | bool | false | - |
| `services` | ServiceConfig | - | - |
| `services.weatherLocation` | QString | - | global-only |
| `services.useFahrenheit` | bool | locale measurement system is Imperial (US or UK) | global-only |
| `services.useFahrenheitPerformance` | bool | false | global-only |
| `services.useTwelveHourClock` | bool | QLocale().timeFormat(QLocale::ShortFormat).toLower().contains("a") | global-only |
| `services.gpuType` | QString | - | global-only |
| `services.visualiserBars` | int | 60 | global-only |
| `services.audioIncrement` | qreal | 0.1 | global-only |
| `services.brightnessIncrement` | qreal | 0.1 | global-only |
| `services.maxVolume` | qreal | 1.0 | global-only |
| `services.smartScheme` | bool | true | global-only |
| `services.defaultPlayer` | QString | "Spotify" | global-only |
| `services.playerAliases` | QVariantList | { vmap({ { "from", "com.github.th_ch.youtube_music" }, { "to", "YT ... | global-only |
| `services.lyricsBackend` | QString | "Auto" | global-only |
| `session` | SessionConfig | - | - |
| `session.enabled` | bool | true | - |
| `session.dragThreshold` | int | 30 | - |
| `session.vimKeybinds` | bool | false | - |
| `session.icons` | SessionIcons | - | - |
| `session.icons.logout` | QString | "logout" | - |
| `session.icons.shutdown` | QString | "power_settings_new" | - |
| `session.icons.hibernate` | QString | "downloading" | - |
| `session.icons.reboot` | QString | "cached" | - |
| `session.commands` | SessionCommands | - | - |
| `session.commands.logout` | QStringList | { "logout" } | - |
| `session.commands.shutdown` | QStringList | { "poweroff" } | - |
| `session.commands.hibernate` | QStringList | { "hibernate" } | - |
| `session.commands.reboot` | QStringList | { "reboot" } | - |
| `sidebar` | SidebarConfig | - | - |
| `sidebar.enabled` | bool | true | - |
| `sidebar.showOnHover` | bool | false | - |
| `sidebar.minHoverThreshold` | int | 200 | - |
| `sidebar.dragThreshold` | int | 80 | - |
| `utilities` | UtilitiesConfig | - | - |
| `utilities.enabled` | bool | true | - |
| `utilities.maxToasts` | int | 4 | - |
| `utilities.cards` | UtilitiesCards | - | - |
| `utilities.cards.keepAwake` | bool | true | - |
| `utilities.cards.recorder` | bool | true | - |
| `utilities.cards.quickToggles` | bool | true | - |
| `utilities.toasts` | UtilitiesToasts | - | - |
| `utilities.toasts.fullscreen` | QString | "off" | - |
| `utilities.toasts.configLoaded` | bool | true | global-only |
| `utilities.toasts.chargingChanged` | bool | true | global-only |
| `utilities.toasts.gameModeChanged` | bool | true | global-only |
| `utilities.toasts.dndChanged` | bool | true | global-only |
| `utilities.toasts.audioOutputChanged` | bool | true | global-only |
| `utilities.toasts.audioInputChanged` | bool | true | global-only |
| `utilities.toasts.capsLockChanged` | bool | true | global-only |
| `utilities.toasts.numLockChanged` | bool | true | global-only |
| `utilities.toasts.kbLayoutChanged` | bool | true | global-only |
| `utilities.toasts.kbLimit` | bool | true | global-only |
| `utilities.toasts.vpnChanged` | bool | true | global-only |
| `utilities.toasts.nowPlaying` | bool | false | global-only |
| `utilities.vpn` | UtilitiesVpn | - | - |
| `utilities.vpn.enabled` | bool | false | global-only |
| `utilities.vpn.provider` | QVariantList | - | global-only |
| `utilities.vpn.selectedProvider` | QString | "" | global-only |
| `utilities.quickToggles` | `EntryList` of `ListEntry {id, enabled}` | - | - |
| `  ↳ id=wifi` | bool | enabled=true | - |
| `  ↳ id=bluetooth` | bool | enabled=true | - |
| `  ↳ id=mic` | bool | enabled=true | - |
| `  ↳ id=settings` | bool | enabled=true | - |
| `  ↳ id=gameMode` | bool | enabled=true | - |
| `  ↳ id=dnd` | bool | enabled=true | - |
| `  ↳ id=vpn` | bool | enabled=false | - |
| `winfo` | WInfoConfig | - | - |
| `paths` | UserPaths | - | - |
| `paths.wallpaperDir` | QString | QStandardPaths::writableLocation(QStandardPaths::PicturesLocation) ... | global-only |
| `paths.lyricsDir` | QString | QStandardPaths::writableLocation(QStandardPaths::MusicLocation) + "... | global-only |
| `paths.sessionGif` | QString | "root:/assets/kurukuru.gif" | - |
| `paths.mediaGif` | QString | "root:/assets/bongocat.gif" | - |
| `paths.noNotifsPic` | QString | "root:/assets/dino.png" | - |
| `paths.lockNoNotifsPic` | QString | "root:/assets/dino.png" | - |

## shell-tokens.json (TokenConfig)

| Key | Type | Default | Notes |
|---|---|---|---|
| `appearance` | AppearanceTokens | - | - |
| `appearance.curves` | AnimCurves | - | - |
| `appearance.curves.emphasized` | QList<qreal> | [0.05, 0, 0.1333, 0.06, 0.1667, 0.4, 0.2083, 0.82, 0.25, 1, 1, 1] | global-only |
| `appearance.curves.emphasizedAccel` | QList<qreal> | [0.3, 0, 0.8, 0.15, 1, 1] | global-only |
| `appearance.curves.emphasizedDecel` | QList<qreal> | [0.05, 0.7, 0.1, 1, 1, 1] | global-only |
| `appearance.curves.standard` | QList<qreal> | [0.2, 0, 0, 1, 1, 1] | global-only |
| `appearance.curves.standardAccel` | QList<qreal> | [0.3, 0, 1, 1, 1, 1] | global-only |
| `appearance.curves.standardDecel` | QList<qreal> | [0, 0, 0, 1, 1, 1] | global-only |
| `appearance.curves.expressiveFastSpatial` | QList<qreal> | [0.42, 1.67, 0.21, 0.9, 1, 1] | global-only |
| `appearance.curves.expressiveDefaultSpatial` | QList<qreal> | [0.38, 1.21, 0.22, 1, 1, 1] | global-only |
| `appearance.curves.expressiveSlowSpatial` | QList<qreal> | [0.39, 1.29, 0.35, 0.98, 1, 1] | global-only |
| `appearance.curves.expressiveFastEffects` | QList<qreal> | [0.31, 0.94, 0.34, 1, 1, 1] | global-only |
| `appearance.curves.expressiveDefaultEffects` | QList<qreal> | [0.34, 0.8, 0.34, 1, 1, 1] | global-only |
| `appearance.curves.expressiveSlowEffects` | QList<qreal> | [0.34, 0.88, 0.34, 1, 1, 1] | global-only |
| `appearance.rounding` | RoundingTokens | - | - |
| `appearance.rounding.extraSmall` | int | 4 | - |
| `appearance.rounding.small` | int | 8 | - |
| `appearance.rounding.medium` | int | 12 | - |
| `appearance.rounding.large` | int | 16 | - |
| `appearance.rounding.largeIncreased` | int | 20 | - |
| `appearance.rounding.extraLarge` | int | 28 | - |
| `appearance.rounding.extraLargeIncreased` | int | 32 | - |
| `appearance.rounding.extraExtraLarge` | int | 48 | - |
| `appearance.rounding.full` | int | INT_MAX | - |
| `appearance.spacing` | SpacingTokens | - | - |
| `appearance.spacing.extraSmall` | int | 4 | - |
| `appearance.spacing.small` | int | 8 | - |
| `appearance.spacing.medium` | int | 12 | - |
| `appearance.spacing.large` | int | 16 | - |
| `appearance.spacing.largeIncreased` | int | 20 | - |
| `appearance.spacing.extraLarge` | int | 28 | - |
| `appearance.spacing.extraLargeIncreased` | int | 32 | - |
| `appearance.spacing.extraExtraLarge` | int | 48 | - |
| `appearance.padding` | PaddingTokens | - | - |
| `appearance.padding.extraSmall` | int | 4 | - |
| `appearance.padding.small` | int | 8 | - |
| `appearance.padding.medium` | int | 12 | - |
| `appearance.padding.large` | int | 16 | - |
| `appearance.padding.largeIncreased` | int | 20 | - |
| `appearance.padding.extraLarge` | int | 28 | - |
| `appearance.padding.extraLargeIncreased` | int | 32 | - |
| `appearance.padding.extraExtraLarge` | int | 48 | - |
| `appearance.fontSize` | FontSizeTokens | - | - |
| `appearance.fontSize.small` | int | 11 | - |
| `appearance.fontSize.smaller` | int | 12 | - |
| `appearance.fontSize.normal` | int | 13 | - |
| `appearance.fontSize.larger` | int | 15 | - |
| `appearance.fontSize.large` | int | 18 | - |
| `appearance.fontSize.extraLarge` | int | 28 | - |
| `appearance.animDurations` | AnimDurationTokens | - | - |
| `appearance.animDurations.small` | int | 200 | global-only |
| `appearance.animDurations.normal` | int | 400 | global-only |
| `appearance.animDurations.large` | int | 600 | global-only |
| `appearance.animDurations.extraLarge` | int | 1000 | global-only |
| `appearance.animDurations.expressiveFastSpatial` | int | 350 | global-only |
| `appearance.animDurations.expressiveDefaultSpatial` | int | 500 | global-only |
| `appearance.animDurations.expressiveSlowSpatial` | int | 650 | global-only |
| `appearance.animDurations.expressiveFastEffects` | int | 150 | global-only |
| `appearance.animDurations.expressiveDefaultEffects` | int | 200 | global-only |
| `appearance.animDurations.expressiveSlowEffects` | int | 300 | global-only |
| `sizes` | SizeTokens | - | - |
| `sizes.bar` | BarTokens | - | - |
| `sizes.bar.innerWidth` | int | 40 | - |
| `sizes.bar.windowPreviewSize` | int | 400 | - |
| `sizes.bar.trayMenuWidth` | int | 300 | - |
| `sizes.bar.batteryWidth` | int | 250 | - |
| `sizes.bar.networkWidth` | int | 320 | - |
| `sizes.bar.kbLayoutWidth` | int | 320 | - |
| `sizes.dashboard` | DashboardTokens | - | - |
| `sizes.dashboard.tabIndicatorHeight` | int | 3 | - |
| `sizes.dashboard.tabIndicatorSpacing` | int | 5 | - |
| `sizes.dashboard.userWidth` | int | 340 | - |
| `sizes.dashboard.logoSize` | int | 30 | - |
| `sizes.dashboard.uptimeSize` | int | 30 | - |
| `sizes.dashboard.dateTimeWidth` | int | 110 | - |
| `sizes.dashboard.mediaWidth` | int | 200 | - |
| `sizes.dashboard.mediaProgressSweep` | int | 180 | - |
| `sizes.dashboard.mediaProgressThickness` | int | 6 | - |
| `sizes.dashboard.resourceProgressThickness` | int | 6 | - |
| `sizes.dashboard.weatherWidth` | int | 275 | - |
| `sizes.dashboard.mediaCoverArtSize` | int | 200 | - |
| `sizes.dashboard.mediaTabWidth` | int | 1000 | - |
| `sizes.dashboard.mediaTabHeight` | int | 320 | - |
| `sizes.dashboard.mediaSectionWidth` | int | 300 | - |
| `sizes.dashboard.perfHeroCardWidth` | int | 400 | - |
| `sizes.dashboard.perfUsageShapeSize` | int | 100 | - |
| `sizes.dashboard.perfStorageTextWidth` | int | 160 | - |
| `sizes.dashboard.perfNetworkCardWidth` | int | 390 | - |
| `sizes.dashboard.perfNetworkCardHeight` | int | 220 | - |
| `sizes.dashboard.perfBattWidth` | int | 150 | - |
| `sizes.dashboard.perfBattWidthSingle` | int | 400 | - |
| `sizes.dashboard.perfBattHeight` | int | 160 | - |
| `sizes.dashboard.perfPlaceholderWidth` | int | 700 | - |
| `sizes.launcher` | LauncherTokens | - | - |
| `sizes.launcher.itemWidth` | int | 600 | - |
| `sizes.launcher.itemHeight` | int | 57 | - |
| `sizes.launcher.wallpaperWidth` | int | 280 | - |
| `sizes.launcher.wallpaperHeight` | int | 200 | - |
| `sizes.notifs` | NotifsTokens | - | - |
| `sizes.notifs.width` | int | 430 | - |
| `sizes.notifs.image` | int | 42 | global-only |
| `sizes.notifs.badge` | int | 20 | - |
| `sizes.osd` | OsdTokens | - | - |
| `sizes.osd.sliderWidth` | int | 30 | - |
| `sizes.osd.sliderHeight` | int | 150 | - |
| `sizes.session` | SessionTokens | - | - |
| `sizes.session.button` | int | 80 | - |
| `sizes.sidebar` | SidebarTokens | - | - |
| `sizes.sidebar.width` | int | 430 | - |
| `sizes.utilities` | UtilitiesTokens | - | - |
| `sizes.utilities.width` | int | 430 | - |
| `sizes.utilities.toastWidth` | int | 430 | - |
| `sizes.lock` | LockTokens | - | - |
| `sizes.lock.heightMult` | qreal | 0.7 | - |
| `sizes.lock.ratio` | qreal | 16.0 / 9.0 | - |
| `sizes.lock.centerWidth` | int | 600 | - |
| `sizes.lock.showWeatherDetailsHeight` | int | 550 | - |
| `sizes.lock.showForecastHeight` | int | 975 | - |
| `sizes.lock.forecastItemWidth` | int | 51 | - |
| `sizes.lock.largeLogoWidth` | int | 320 | - |
| `sizes.lock.largeFontWidth` | int | 400 | - |
| `sizes.lock.fetch4LinesHeight` | int | 600 | - |
| `sizes.lock.fetch3LinesHeight` | int | 500 | - |
| `sizes.lock.showColourBoxRowHeight` | int | 570 | - |
| `sizes.winfo` | WInfoTokens | - | - |
| `sizes.winfo.heightMult` | qreal | 0.7 | - |
| `sizes.winfo.detailsWidth` | qreal | 500 | - |
| `sizes.nexus` | NexusTokens | - | - |
| `sizes.nexus.heightMult` | qreal | 0.7 | - |
| `sizes.nexus.ratio` | qreal | 16.0 / 9.0 | - |
| `sizes.nexus.minWidth` | int | 800 | - |
| `sizes.nexus.minHeight` | int | 500 | - |
| `sizes.nexus.maxNavWidth` | int | 600 | - |
| `sizes.nexus.maxContentWidth` | int | 800 | - |
| `sizes.nexus.popupWidth` | int | 300 | - |
| `sizes.nexus.minPopupHeight` | int | 200 | - |
| `sizes.nexus.maxPopupHeight` | int | 800 | - |
| `sizes.nexus.networkShowEthDetailWidth` | int | 620 | - |
| `sizes.nexus.networkShowVpnDetailWidth` | int | 620 | - |
| `sizes.nexus.maxDialogWidth` | int | 400 | - |
| `sizes.nexus.maxDialogHeight` | int | 600 | - |
| `sizes.nexus.textFieldWidth` | int | 250 | - |
| `sizes.nexus.smallTextFieldWidth` | int | 100 | - |

## Facts the tables cannot carry

- **`winfo` has no keys.** `WInfoConfig` is intentionally empty (`winfoconfig.hpp:7-8`); window
  info sizes live in `sizes.winfo.*` of the tokens file.
- **Scales multiply tokens.** `appearance.{rounding,spacing,padding}.scale`,
  `appearance.anim.durations.scale` and `appearance.font.scale` are multipliers; the named
  values (`extraSmall` ... `full`, the animation durations) are computed from the token file and
  are read-only, never serialized (`appearanceconfig.cpp:32-142,167-207`, `font.cpp:22-25,252-258`).
- **`appearance.fontSize` is dead.** Nothing reads the `FontSizeTokens` group: a repository-wide
  search for `fontSize` finds only its declaration and construction (`tokens.hpp:144,154`).
  Letter sizes come from `appearance.font.<style>.<size>`.
- **Global-only set.** The code is authoritative; the upstream README list is stale on four
  keys in two groups: it names `lock.enableFprint` and `lock.maxFprintTries`, which do
  not exist, and omits the global-only `lock.enableHowdy`, `lock.maxHowdyTries`,
  `lock.triggerHowdyOnWake` and `utilities.vpn.selectedProvider`.
- **Per-monitor token files only affect `sizes.*`.** The token groups under `appearance.*`
  (curves, rounding, spacing, padding, animDurations) are bound to the global token instance
  (`config.cpp:97-107`, `tokensattached.cpp:81-84`), so per-monitor copies of those keys do
  nothing. Per-monitor `appearance.*.scale` in `shell.json` does apply, because `Tokens.*`
  resolves the screen's own appearance objects.
- **`services` section name.** The JSON key is `services` while the C++ property is also
  `services`; QML reads it as `Config.services.*` (`config.hpp:61`).

## Verification

Extracted 2026-09-19 by scanning every `CONFIG_PROPERTY`, `CONFIG_GLOBAL_PROPERTY`,
`CONFIG_SUBOBJECT`, `CONFIG_LIST` and `CONFIG_GLOBAL_LIST` invocation in
`plugin/src/Caelestia/Config/*.hpp` with a brace-aware parser, then reviewed by hand against the
headers. Font style defaults were read from `AppearanceFont`'s constructor rather than the macro
defaults. Key acceptance was additionally checked against a running shell: a probe config that
listens to `GlobalConfig.unknownOption` and loads a copy of a real user config reports exactly
the keys that the schema does not declare.

The earlier revision of [40_config.md](40_config.md) documented the macro as
`CONFIG_PROPERTY(type, name, jsonKey, defaultValue)`; the macros take no JSON key, the property
name is the key.
