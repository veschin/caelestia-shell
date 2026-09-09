pragma ComponentBehavior: Bound

import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import Quickshell
import Quickshell.Io
import Caelestia.Config
import qs.components
import qs.services
import qs.utils
import qs.modules.bar.components.status

StyledRect {
    id: root

    property color colour: Colours.palette.m3secondary
    readonly property alias items: iconColumn

    readonly property int spacing: Tokens.spacing.medium / 2

    // Index of the first/last entry that isn't collapsed, for edge margin gating
    readonly property int firstPresent: {
        const values = model.values;
        for (let i = 0; i < values.length; i++)
            if (!collapsed(values[i]))
                return i;
        return -1;
    }
    readonly property int lastPresent: {
        const values = model.values;
        for (let i = values.length - 1; i >= 0; i--)
            if (!collapsed(values[i]))
                return i;
        return -1;
    }

    // Entries that can shrink to nothing, spacing included
    function collapsed(entry: var): bool {
        if (entry.id === "lockStatus")
            return !Hypr.capsLock && !Hypr.numLock;
        return false;
    }

    color: Colours.tPalette.m3surfaceContainer
    radius: Tokens.rounding.full

    clip: true
    implicitWidth: Tokens.sizes.bar.innerWidth
    implicitHeight: iconColumn.implicitHeight + Tokens.padding.medium * 2

    ColumnLayout {
        id: iconColumn

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.bottomMargin: Tokens.padding.medium

        spacing: 0

        Repeater {
            model: ScriptModel {
                id: model

                values: root.Config.bar.statusIcons.values.filter(e => e.enabled)
            }

            DelegateChooser {
                role: "id"

                DelegateChoice {
                    roleValue: "lockStatus"
                    delegate: EntryWrapper {
                        LockStatus {
                            colour: root.colour
                            parentSpacing: root.spacing
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "audio"
                    delegate: EntryWrapper {
                        margin: Tokens.spacing.extraSmall / 2

                        MaterialIcon {
                            animate: true
                            text: Icons.getVolumeIcon(Audio.volume, Audio.muted)
                            color: root.colour
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "microphone"
                    delegate: EntryWrapper {
                        margin: Tokens.spacing.extraSmall / 2
                        name: "audio" // Mic opens audio popout

                        MaterialIcon {
                            animate: true
                            text: Icons.getMicVolumeIcon(Audio.sourceVolume, Audio.sourceMuted)
                            color: root.colour
                            fontStyle: Tokens.font.icon.medium
                            fill: 1
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "kbLayout"
                    delegate: EntryWrapper {
                        StyledText {
                            animate: true
                            text: Hypr.kbLayout
                            color: root.colour
                            font: Tokens.font.mono.medium
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "network"
                    delegate: EntryWrapper {
                        MaterialIcon {
                            animate: true
                            text: Nmcli.activeEthernet ? "cable" : Nmcli.active ? Icons.getNetworkIcon(Nmcli.active.strength ?? 0) : "wifi_off"
                            color: root.colour
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "bluetooth"
                    delegate: EntryWrapper {
                        BluetoothStatus {
                            colour: root.colour
                        }
                    }
                }
                DelegateChoice {
                    roleValue: "battery"
                    delegate: EntryWrapper {
                        BatteryStatus {
                            colour: root.colour
                        }
                    }
                }
            }
        }
        // VPN status
        WrappedLoader {
            name: "vpn"
            active: Config.bar.status?.showVpn !== false

            sourceComponent: Item {
                id: vpnItem

                property bool vpnActive: false

                implicitWidth: vpnIcon.implicitWidth
                implicitHeight: vpnIcon.implicitHeight

                MaterialIcon {
                    id: vpnIcon

                    anchors.centerIn: parent
                    animate: true
                    text: vpnItem.vpnActive ? "vpn_key" : "vpn_key_off"
                    color: vpnItem.vpnActive ? Colours.palette.m3primary : root.colour
                }

                Timer {
                    running: true
                    repeat: true
                    interval: 5000
                    triggeredOnStart: true
                    onTriggered: vpnProc.running = true
                }

                Process {
                    id: vpnProc

                    command: ["bash", Quickshell.env("HOME") + "/.local/bin/vpn-status.sh"]
                    stdout: StdioCollector {
                        onStreamFinished: {
                            try {
                                const data = JSON.parse(text);
                                vpnItem.vpnActive = data.anyActive;
                            } catch (e) {
                                vpnItem.vpnActive = false;
                            }
                        }
                    }
                }
            }
        }

        // Claude API limits
        WrappedLoader {
            name: "ailimits"
            active: Config.bar.status?.showClaude !== false

            sourceComponent: Item {
                id: claudeItem

                property real fiveHourUtil: -1
                property string resetsAt: ""
                property real lastFetchTime: 0
                property bool isLoading: false
                property int tick: 0

                readonly property color colour: {
                    if (fiveHourUtil >= 80) return Colours.palette.m3error;
                    if (fiveHourUtil >= 50) return Colours.palette.m3tertiary;
                    return root.colour;
                }

                property string resetStr: {
                    void(tick);
                    return formatReset(resetsAt);
                }

                property string tooltipStr: {
                    if (fiveHourUtil < 0)
                        return isLoading ? "загрузка..." : "нет данных";
                    if (fiveHourUtil === 0)
                        return "лимиты свободны";
                    return Math.round(fiveHourUtil) + "%" + (resetStr ? " | сброс через " + resetStr : "");
                }

                function shouldFetch(): bool {
                    return Date.now() - lastFetchTime > 120000;
                }

                function formatReset(iso: string): string {
                    if (!iso) return "";
                    const diff = new Date(iso) - new Date();
                    if (diff <= 0) return "скоро";
                    const h = Math.floor(diff / 3600000);
                    const m = Math.floor((diff % 3600000) / 60000);
                    if (h > 0) return h + "ч " + m + "м";
                    return m + "м";
                }

                function parseData(raw: string): void {
                    try {
                        const data = JSON.parse(raw);
                        if (!data.error && data.five_hour) {
                            fiveHourUtil = data.five_hour.utilization;
                            resetsAt = data.five_hour.resets_at ?? "";
                        }
                    } catch (e) {}
                }

                implicitWidth: claudeIcon.implicitWidth
                implicitHeight: claudeIcon.implicitHeight

                MaterialIcon {
                    id: claudeIcon

                    anchors.centerIn: parent
                    text: "smart_toy"
                    color: claudeItem.colour

                    SequentialAnimation on opacity {
                        running: claudeItem.isLoading
                        loops: Animation.Infinite
                        alwaysRunToEnd: true

                        Anim {
                            from: 1
                            to: 0.3
                            duration: Tokens.anim.durations.large
                            easing: Tokens.anim.standardAccel
                        }
                        Anim {
                            from: 0.3
                            to: 1
                            duration: Tokens.anim.durations.large
                            easing: Tokens.anim.standardDecel
                        }
                    }
                }

                MouseArea {
                    id: mouseArea
                    anchors.fill: parent
                    hoverEnabled: true
                    acceptedButtons: Qt.NoButton
                    onContainsMouseChanged: {
                        if (containsMouse && claudeItem.shouldFetch()) {
                            claudeItem.isLoading = true;
                            claudeProc.running = true;
                        }
                    }
                }

                // upstream removed the Tooltip control in v2.3; native attached ToolTip instead
                ToolTip.text: claudeItem.tooltipStr
                ToolTip.visible: mouseArea.containsMouse
                ToolTip.delay: 400

                FileView {
                    path: Quickshell.env("HOME") + "/.cache/claude-limits.json"
                    onLoaded: claudeItem.parseData(text())
                    watchChanges: true
                    onFileChanged: reload()
                }

                Timer {
                    running: true
                    repeat: true
                    interval: 120000
                    triggeredOnStart: true
                    onTriggered: claudeProc.running = true
                }

                Timer {
                    running: claudeItem.resetsAt !== ""
                    repeat: true
                    interval: 60000
                    onTriggered: claudeItem.tick++
                }

                Process {
                    id: claudeProc
                    command: ["bash", Quickshell.env("HOME") + "/.local/bin/claude-limits.sh"]
                    stdout: StdioCollector {
                        onStreamFinished: {
                            claudeItem.isLoading = false;
                            claudeItem.lastFetchTime = Date.now();
                            claudeItem.parseData(text);
                        }
                    }
                }
            }
        }

        WrappedLoader {
            name: "web3"
            active: true
            sourceComponent: Web3Progress {
                colour: root.colour
            }
        }
    }

    component EntryWrapper: Item {
        required property var modelData
        required property int index
        property int margin: root.spacing / 2
        readonly property bool present: !root.collapsed(modelData)
        property real topGap: present && index !== root.firstPresent ? margin : 0
        property real bottomGap: present && index !== root.lastPresent ? margin : 0
        default property Item item
        property string name: modelData.id.toLowerCase()

        Layout.topMargin: Math.round(topGap)
        Layout.bottomMargin: Math.round(bottomGap)
        Layout.alignment: Qt.AlignHCenter

        implicitWidth: item?.implicitWidth ?? 0
        implicitHeight: item?.implicitHeight ?? 0

        children: item

        Behavior on topGap {
            Anim {
                type: Anim.SlowEffects
            }
        }

        Behavior on bottomGap {
            Anim {
                type: Anim.SlowEffects
            }
        }
    }
    component WrappedLoader: Loader {
        required property string name

        Layout.alignment: Qt.AlignHCenter
        visible: active
    }
}
