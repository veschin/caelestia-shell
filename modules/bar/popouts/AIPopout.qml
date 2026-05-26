pragma ComponentBehavior: Bound

import qs.components
import qs.components.controls
import qs.services
import Caelestia.Config
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts

ColumnLayout {
    id: root

    property real cFive: -1
    property real cSeven: -1
    property string cFiveR: ""
    property string cSevenR: ""
    property string cSub: ""
    property string cTier: ""
    property string cErr: ""

    property real zPri: -1
    property real zSec: -1
    property string zPriR: ""
    property string zSecR: ""
    property string zPriL: "tokens"
    property string zSecL: "time"
    property string zSub: ""
    property string zErr: ""

    property real xPri: -1
    property real xSec: -1
    property string xPriR: ""
    property string xSecR: ""
    property string xPriL: "5-hour"
    property string xSecL: "weekly"
    property string xSub: ""
    property string xErr: ""

    property int claudeRun: 0
    property int glmRun: 0

    readonly property string claudePill: root.cSub

    function colorFor(util: real): color {
        if (util < 0)
            return Colours.palette.m3onSurfaceVariant;
        if (util >= 80)
            return Colours.palette.m3error;
        if (util >= 50)
            return Colours.palette.m3tertiary;
        return Colours.palette.m3primary;
    }

    function formatReset(iso: string): string {
        if (!iso)
            return "";
        const diff = new Date(iso) - new Date();
        if (diff <= 0)
            return qsTr("soon");
        const d = Math.floor(diff / 86400000);
        const h = Math.floor((diff % 86400000) / 3600000);
        const m = Math.floor((diff % 3600000) / 60000);
        if (d > 0)
            return d + "d " + h + "h";
        if (h > 0)
            return h + "h " + m + "m";
        return m + "m";
    }

    function parseClaude(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.cErr = d.error;
                root.cFive = -1;
                root.cSeven = -1;
                return;
            }
            root.cErr = "";
            root.cFive = d.five_hour ? d.five_hour.utilization : -1;
            root.cSeven = d.seven_day ? d.seven_day.utilization : -1;
            root.cFiveR = d.five_hour ? (d.five_hour.resets_at ?? "") : "";
            root.cSevenR = d.seven_day ? (d.seven_day.resets_at ?? "") : "";
            root.cSub = d.subscription || "";
            root.cTier = d.rateTier || "";
        } catch (e) {}
    }

    function parseZai(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.zErr = d.error;
                root.zPri = -1;
                root.zSec = -1;
                return;
            }
            root.zErr = "";
            root.zPri = d.primary ? d.primary.utilization : -1;
            root.zSec = d.secondary ? d.secondary.utilization : -1;
            root.zPriR = d.primary ? (d.primary.resets_at ?? "") : "";
            root.zSecR = d.secondary ? (d.secondary.resets_at ?? "") : "";
            root.zPriL = (d.primary && d.primary.label) || "tokens";
            root.zSecL = (d.secondary && d.secondary.label) || "time";
            root.zSub = d.subscription || "";
        } catch (e) {}
    }

    function parseCodex(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.xErr = d.error;
                root.xPri = -1;
                root.xSec = -1;
                return;
            }
            root.xErr = "";
            root.xPri = d.primary ? d.primary.utilization : -1;
            root.xSec = d.secondary ? d.secondary.utilization : -1;
            root.xPriR = d.primary ? (d.primary.resets_at ?? "") : "";
            root.xSecR = d.secondary ? (d.secondary.resets_at ?? "") : "";
            root.xPriL = (d.primary && d.primary.label) || "5-hour";
            root.xSecL = (d.secondary && d.secondary.label) || "weekly";
            root.xSub = d.subscription || "";
        } catch (e) {}
    }

    function parseActivity(raw: string): void {
        try {
            const d = JSON.parse(raw);
            root.claudeRun = d.claude?.active ?? 0;
            root.glmRun = d.glm?.active ?? 0;
        } catch (e) {}
    }

    width: 220
    spacing: Tokens.spacing.large

    FileView {
        path: Quickshell.env("HOME") + "/.cache/claude-limits.json"
        onLoaded: root.parseClaude(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/zai-limits.json"
        onLoaded: root.parseZai(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/codex-limits.json"
        onLoaded: root.parseCodex(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/agents-activity.json"
        onLoaded: root.parseActivity(text())
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: claudeProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/claude-limits.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.parseClaude(text)
        }
    }

    Process {
        id: zaiProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/zai-limits.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.parseZai(text)
        }
    }

    Process {
        id: codexProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/codex-limits.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.parseCodex(text)
        }
    }

    Process {
        id: activityProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/agents-activity.sh"]
    }

    Component.onCompleted: {
        claudeProc.running = true;
        zaiProc.running = true;
        codexProc.running = true;
        activityProc.running = true;
    }

    Timer {
        running: true
        repeat: true
        interval: 300000
        onTriggered: {
            claudeProc.running = true;
            zaiProc.running = true;
            codexProc.running = true;
        }
    }

    Timer {
        running: true
        repeat: true
        interval: 10000
        onTriggered: activityProc.running = true
    }

    component LimitGauge: ColumnLayout {
        id: gauge

        required property real util
        required property string label
        required property string reset

        spacing: Tokens.spacing.smaller

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 56
            implicitHeight: 56

            CircularProgress {
                anchors.fill: parent
                value: gauge.util >= 0 ? gauge.util / 100 : 0
                strokeWidth: 4
                fgColour: root.colorFor(gauge.util)
                bgColour: Colours.palette.m3surfaceContainerHighest

                Behavior on value {
                    Anim {}
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: gauge.util >= 0 ? Math.round(gauge.util) + "%" : "-"
                font.pointSize: Tokens.font.size.normal
                font.weight: 500
                color: root.colorFor(gauge.util)
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: gauge.label
            font.pointSize: Tokens.font.size.smaller
            color: Colours.palette.m3onSurfaceVariant
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: implicitHeight
            text: gauge.reset.length > 0 ? root.formatReset(gauge.reset) : ""
            font.pointSize: Tokens.font.size.smaller
            font.family: Tokens.font.family.mono
            color: Colours.palette.m3onSurfaceVariant
        }
    }

    component InstancesGauge: ColumnLayout {
        id: gauge

        required property int count
        required property bool tracked

        readonly property color accent: !tracked ? Colours.palette.m3onSurfaceVariant : (count > 0 ? Colours.palette.m3primary : Colours.palette.m3onSurfaceVariant)

        spacing: Tokens.spacing.smaller

        Item {
            Layout.alignment: Qt.AlignHCenter
            implicitWidth: 56
            implicitHeight: 56

            CircularProgress {
                id: ring
                anchors.fill: parent
                value: gauge.tracked && gauge.count > 0 ? 1 : 0
                strokeWidth: 4
                fgColour: gauge.accent
                bgColour: Colours.palette.m3surfaceContainerHighest

                Behavior on value {
                    Anim {}
                }

                SequentialAnimation on opacity {
                    running: gauge.tracked && gauge.count > 0
                    loops: Animation.Infinite
                    alwaysRunToEnd: true

                    Anim {
                        from: 1
                        to: 0.55
                        duration: 1400
                    }
                    Anim {
                        from: 0.55
                        to: 1
                        duration: 1400
                    }
                }
            }

            StyledText {
                anchors.centerIn: parent
                text: gauge.tracked ? gauge.count : "-"
                font.pointSize: Tokens.font.size.normal
                font.weight: 500
                color: gauge.accent
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            text: "inst"
            font.pointSize: Tokens.font.size.smaller
            color: Colours.palette.m3onSurfaceVariant
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.preferredHeight: implicitHeight
            text: ""
            font.pointSize: Tokens.font.size.smaller
            font.family: Tokens.font.family.mono
            color: Colours.palette.m3onSurfaceVariant
        }
    }

    component ServiceRow: ColumnLayout {
        id: row

        required property string title
        required property string pill
        required property string err
        required property real pUtil
        required property real sUtil
        required property string pLabel
        required property string sLabel
        required property string pReset
        required property string sReset
        property int activeRun: 0
        property bool activityTracked: true

        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.normal

            StyledText {
                text: row.title
                font.weight: 500
                font.pointSize: Tokens.font.size.normal
                color: Colours.palette.m3onSurface
            }

            StyledRect {
                visible: row.pill.length > 0
                color: Colours.palette.m3secondaryContainer
                radius: height / 2
                implicitWidth: pillText.implicitWidth + Tokens.spacing.normal * 2
                implicitHeight: pillText.implicitHeight + Tokens.spacing.small

                StyledText {
                    id: pillText
                    anchors.centerIn: parent
                    text: row.pill
                    color: Colours.palette.m3onSecondaryContainer
                    font.pointSize: Tokens.font.size.smaller
                    font.family: Tokens.font.family.mono
                    font.weight: 500
                }
            }
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.maximumWidth: 200
            visible: row.err.length > 0
            text: row.err
            font.pointSize: Tokens.font.size.smaller
            font.italic: true
            color: Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
            horizontalAlignment: Text.AlignHCenter
        }

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            spacing: Tokens.spacing.normal

            LimitGauge {
                util: row.pUtil
                label: row.pLabel
                reset: row.pReset
            }

            LimitGauge {
                util: row.sUtil
                label: row.sLabel
                reset: row.sReset
            }

            InstancesGauge {
                count: row.activeRun
                tracked: row.activityTracked
            }
        }
    }

    ServiceRow {
        title: qsTr("Claude Code")
        pill: root.claudePill
        err: root.cErr
        pUtil: root.cFive
        sUtil: root.cSeven
        pLabel: qsTr("5-hour")
        sLabel: qsTr("7-day")
        pReset: root.cFiveR
        sReset: root.cSevenR
        activeRun: root.claudeRun
        activityTracked: true
    }

    ServiceRow {
        title: qsTr("Z.AI Coding")
        pill: root.zSub
        err: root.zErr
        pUtil: root.zPri
        sUtil: root.zSec
        pLabel: root.zPriL
        sLabel: root.zSecL
        pReset: root.zPriR
        sReset: root.zSecR
        activeRun: root.glmRun
        activityTracked: true
    }

    ServiceRow {
        title: qsTr("Codex / ChatGPT")
        pill: root.xSub
        err: root.xErr
        pUtil: root.xPri
        sUtil: root.xSec
        pLabel: root.xPriL
        sLabel: root.xSecL
        pReset: root.xPriR
        sReset: root.xSecR
        activeRun: 0
        activityTracked: false
    }
}
