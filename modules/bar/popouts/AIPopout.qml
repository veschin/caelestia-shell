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

    /*
    property real cFive: -1;
    property real cSeven: -1;
    property string cFiveR: "";
    property string cSevenR: "";
    property string cSub: "";
    property string cTier: "";
    property string cErr: "";
    */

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
    property real x2Pri: -1
    property real x2Sec: -1
    property string x2PriR: ""
    property string x2SecR: ""
    property string x2PriL: "5-hour"
    property string x2SecL: "weekly"
    property string x2Sub: ""
    property string x2Err: ""

    property real kPri: -1
    property real kSec: -1
    property string kPriR: ""
    property string kSecR: ""
    property string kPriL: "5-hour"
    property string kSecL: "weekly"
    property string kSub: ""
    property string kErr: ""

    property real oPri: -1
    property real oSec: -1
    property string oPriR: ""
    property string oSecR: ""
    property string oPriL: "5-hour"
    property string oSecL: "weekly"
    property string oSub: ""
    property string oErr: ""

    /* property int claudeRun: 0; */
    property int glmRun: 0

    /* readonly property string claudePill: root.cSub; */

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

    /*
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
    */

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

    function parseCodex2(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.x2Err = d.error;
                root.x2Pri = -1;
                root.x2Sec = -1;
                return;
            }
            root.x2Err = "";
            root.x2Pri = d.primary ? d.primary.utilization : -1;
            root.x2Sec = d.secondary ? d.secondary.utilization : -1;
            root.x2PriR = d.primary ? (d.primary.resets_at ?? "") : "";
            root.x2SecR = d.secondary ? (d.secondary.resets_at ?? "") : "";
            root.x2PriL = (d.primary && d.primary.label) || "5-hour";
            root.x2SecL = (d.secondary && d.secondary.label) || "weekly";
            root.x2Sub = d.subscription || "";
        } catch (e) {}
    }

    function parseKimi(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.kErr = d.error;
                root.kPri = -1;
                root.kSec = -1;
                return;
            }
            root.kErr = "";
            root.kPri = d.primary ? d.primary.utilization : -1;
            root.kSec = d.secondary ? d.secondary.utilization : -1;
            root.kPriR = d.primary ? (d.primary.resets_at ?? "") : "";
            root.kSecR = d.secondary ? (d.secondary.resets_at ?? "") : "";
            root.kPriL = (d.primary && d.primary.label) || "5-hour";
            root.kSecL = (d.secondary && d.secondary.label) || "weekly";
            root.kSub = d.subscription || "";
        } catch (e) {}
    }

    function parseOpenCode(raw: string): void {
        try {
            const d = JSON.parse(raw);
            if (d.error) {
                root.oErr = d.error;
                root.oPri = -1;
                root.oSec = -1;
                return;
            }
            root.oErr = "";
            root.oPri = d.primary ? d.primary.utilization : -1;
            root.oSec = d.secondary ? d.secondary.utilization : -1;
            root.oPriR = d.primary ? (d.primary.resets_at ?? "") : "";
            root.oSecR = d.secondary ? (d.secondary.resets_at ?? "") : "";
            root.oPriL = (d.primary && d.primary.label) || "5-hour";
            root.oSecL = (d.secondary && d.secondary.label) || "weekly";
            root.oSub = d.subscription || "";
        } catch (e) {}
    }

    function parseActivity(raw: string): void {
        try {
            const d = JSON.parse(raw);
            // Claude activity is intentionally disabled.
            root.glmRun = d.glm?.active ?? 0;
        } catch (e) {}
    }

    width: 220
    spacing: Tokens.spacing.large

    /*
    FileView {
        path: Quickshell.env("HOME") + "/.cache/claude-limits.json"
        onLoaded: root.parseClaude(text())
        watchChanges: true
        onFileChanged: reload()
    }
    */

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
        path: Quickshell.env("HOME") + "/.cache/codex1-limits.json"
        onLoaded: root.parseCodex2(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/kimi-code-limits.json"
        onLoaded: root.parseKimi(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/opencode-go-limits.json"
        onLoaded: root.parseOpenCode(text())
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        path: Quickshell.env("HOME") + "/.cache/agents-activity.json"
        onLoaded: root.parseActivity(text())
        watchChanges: true
        onFileChanged: reload()
    }

    /*
    Process {
        id: claudeProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/claude-limits.sh"]
        stdout: StdioCollector {
            onStreamFinished: root.parseClaude(text)
        }
    }
    */

    Process {
        id: usageProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/omp-usage-refresh.sh"]
    }

    Process {
        id: activityProc
        command: ["bash", Quickshell.env("HOME") + "/.local/bin/agents-activity.sh"]
    }

    Component.onCompleted: {
        // claudeProc.running = true;
        usageProc.running = true;
        activityProc.running = true;
    }

    Timer {
        running: true
        repeat: true
        interval: 300000
        onTriggered: {
            // claudeProc.running = true;
            // zaiProc.running = true;
            usageProc.running = true;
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
        implicitWidth: 56
        Layout.preferredWidth: 56
        Layout.minimumWidth: 56
        Layout.maximumWidth: 56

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
            Layout.fillWidth: true
            Layout.maximumWidth: 56
            text: gauge.label
            font.pointSize: Tokens.font.size.smaller
            color: Colours.palette.m3onSurfaceVariant
            wrapMode: Text.WordWrap
            maximumLineCount: 2
            horizontalAlignment: Text.AlignHCenter
        }

        StyledText {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            Layout.maximumWidth: 56
            Layout.preferredHeight: implicitHeight
            text: gauge.reset.length > 0 ? root.formatReset(gauge.reset) : ""
            font.pointSize: Tokens.font.size.smaller
            font.family: Tokens.font.family.mono
            color: Colours.palette.m3onSurfaceVariant
            elide: Text.ElideRight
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

        Layout.alignment: Qt.AlignHCenter
        Layout.fillWidth: true
        spacing: Tokens.spacing.small

        RowLayout {
            Layout.alignment: Qt.AlignHCenter
            Layout.fillWidth: true
            spacing: Tokens.spacing.smaller

            StyledText {
                Layout.minimumWidth: 0
                Layout.fillWidth: true
                Layout.maximumWidth: 140
                text: row.title
                font.weight: 500
                font.pointSize: Tokens.font.size.normal
                color: Colours.palette.m3onSurface
                elide: Text.ElideRight
            }

            StyledRect {
                visible: row.pill.length > 0 && row.pill !== row.title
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
            Layout.fillWidth: true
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

        }
    }

    /*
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
    */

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
    }

    ServiceRow {
        title: qsTr("Kimi Code")
        pill: root.kSub
        err: root.kErr
        pUtil: root.kPri
        sUtil: root.kSec
        pLabel: root.kPriL
        sLabel: root.kSecL
        pReset: root.kPriR
        sReset: root.kSecR
    }

    ServiceRow {
        title: qsTr("OpenCode Go")
        pill: root.oSub
        err: root.oErr
        pUtil: root.oPri
        sUtil: root.oSec
        pLabel: root.oPriL
        sLabel: root.oSecL
        pReset: root.oPriR
        sReset: root.oSecR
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
    }

    ServiceRow {
        title: qsTr("Codex / ChatGPT")
        pill: root.x2Sub
        err: root.x2Err
        pUtil: root.x2Pri
        sUtil: root.x2Sec
        pLabel: root.x2PriL
        sLabel: root.x2SecL
        pReset: root.x2PriR
        sReset: root.x2SecR
    }
}
