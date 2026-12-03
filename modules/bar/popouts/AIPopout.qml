pragma ComponentBehavior: Bound

import qs.components
import qs.components.controls
import qs.services
import Caelestia.Config
import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root

    property double nowMs: Date.now()
    property var codexData: emptyProvider()
    property var zaiData: emptyProvider()
    property var openCodeData: emptyProvider()
    property var alibabaData: emptyProvider()
    property var deepseekData: emptyProvider()

    function reloadAll(): void {
        nowMs = Date.now();
        codexFile.reload();
        zaiFile.reload();
        openCodeFile.reload();
        alibabaFile.reload();
        deepseekFile.reload();
    }
    function emptyProvider(): var {
        return {
            limits: [],
            subscription: "",
            error: ""
        };
    }

    function parseProvider(raw: string): var {
        try {
            const data = JSON.parse(raw);
            if (data.error) {
                return {
                    limits: [],
                    subscription: String(data.subscription || ""),
                    error: String(data.error)
                };
            }

            const source = Array.isArray(data.limits) ? data.limits : [data.primary, data.secondary];
            const limits = [];
            for (const item of source) {
                if (!item || typeof item !== "object")
                    continue;

                const utilization = Number(item.utilization);
                if (!Number.isFinite(utilization) || utilization < 0)
                    continue;

                limits.push({
                    label: String(item.label || qsTr("Limit")),
                    utilization: utilization,
                    reset: String(item.resets_at || ""),
                    text: String(item.text || "")
                });
            }

            return {
                limits: limits,
                subscription: String(data.subscription || ""),
                error: ""
            };
        } catch (e) {
            return {
                limits: [],
                subscription: "",
                error: qsTr("Invalid data")
            };
        }
    }

    function colorFor(utilization: real): color {
        if (utilization >= 80)
            return Colours.palette.m3error;
        if (utilization >= 50)
            return Colours.palette.m3tertiary;
        return Colours.palette.m3primary;
    }

    function progressFor(utilization: real): real {
        return Math.max(0, Math.min(1, utilization / 100));
    }

    function formatPercent(utilization: real): string {
        if (utilization > 999)
            return ">999%";
        return Math.round(utilization) + "%";
    }

    function formatReset(iso: string, nowMs: double): string {
        if (!iso)
            return "";

        const diff = new Date(iso).getTime() - nowMs;
        if (!Number.isFinite(diff))
            return "";
        if (diff <= 0)
            return qsTr("soon");

        const days = Math.floor(diff / 86400000);
        const hours = Math.floor((diff % 86400000) / 3600000);
        const minutes = Math.floor((diff % 3600000) / 60000);
        if (days > 0)
            return days + "d " + hours + "h";
        if (hours > 0)
            return hours + "h " + minutes + "m";
        return minutes + "m";
    }

    width: 400
    spacing: 0

    FileView {
        id: codexFile
        path: Quickshell.env("HOME") + "/.cache/codex-limits.json"
        onLoaded: {
            root.nowMs = Date.now();
            root.codexData = root.parseProvider(text());
        }
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: zaiFile
        path: Quickshell.env("HOME") + "/.cache/zai-limits.json"
        onLoaded: {
            root.nowMs = Date.now();
            root.zaiData = root.parseProvider(text());
        }
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: openCodeFile
        path: Quickshell.env("HOME") + "/.cache/opencode-go-limits.json"
        onLoaded: {
            root.nowMs = Date.now();
            root.openCodeData = root.parseProvider(text());
        }
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: alibabaFile
        path: Quickshell.env("HOME") + "/.cache/alibaba-token-plan-limits.json"
        onLoaded: {
            root.nowMs = Date.now();
            root.alibabaData = root.parseProvider(text());
        }
        watchChanges: true
        onFileChanged: reload()
    }

    FileView {
        id: deepseekFile
        path: Quickshell.env("HOME") + "/.cache/deepseek-limits.json"
        onLoaded: {
            root.nowMs = Date.now();
            root.deepseekData = root.parseProvider(text());
        }
        watchChanges: true
        onFileChanged: reload()
    }

    Process {
        id: usageProc

        command: ["bash", Quickshell.env("HOME") + "/.local/bin/omp-usage-refresh.sh"]
        onExited: root.reloadAll()
    }

    Component.onCompleted: usageProc.running = true

    Timer {
        running: true
        repeat: true
        interval: 300000
        onTriggered: usageProc.running = true
    }


    component LimitRow: RowLayout {
        id: limitRow

        required property var limit

        Layout.fillWidth: true
        spacing: Tokens.spacing.medium

        StyledText {
            Layout.preferredWidth: 178
            Layout.minimumWidth: 178
            Layout.maximumWidth: 178
            text: String(limitRow.limit.label || qsTr("Limit"))
            font.pointSize: Tokens.font.body.small.pointSize * 0.83
            color: Colours.palette.m3onSurface
            elide: Text.ElideRight
        }

        StyledRect {
            Layout.fillWidth: true
            Layout.minimumWidth: 56
            implicitHeight: 4
            radius: height / 2
            color: Colours.palette.m3surfaceContainerHighest
            clip: true

            StyledRect {
                anchors.left: parent.left
                anchors.top: parent.top
                anchors.bottom: parent.bottom
                width: parent.width * root.progressFor(limitRow.limit.utilization)
                radius: height / 2
                color: root.colorFor(limitRow.limit.utilization)

                Behavior on width {
                    Anim {}
                }
            }
        }

        StyledText {
            Layout.preferredWidth: limitRow.limit.text ? 62 : 34
            Layout.minimumWidth: limitRow.limit.text ? 62 : 34
            Layout.maximumWidth: limitRow.limit.text ? 62 : 34
            text: limitRow.limit.text || root.formatPercent(limitRow.limit.utilization)
            font.pointSize: Tokens.font.body.small.pointSize * 0.83
            font.family: Tokens.font.mono.medium.family
            font.weight: 500
            color: limitRow.limit.text ? Colours.palette.m3onSurface : root.colorFor(limitRow.limit.utilization)
            horizontalAlignment: Text.AlignRight
        }

        StyledText {
            Layout.preferredWidth: 62
            Layout.minimumWidth: 62
            Layout.maximumWidth: 62
            text: root.formatReset(String(limitRow.limit.reset || ""), root.nowMs)
            font.pointSize: Tokens.font.body.small.pointSize * 0.83
            font.family: Tokens.font.mono.medium.family
            color: Colours.palette.m3onSurfaceVariant
            horizontalAlignment: Text.AlignRight
        }
    }

    component ServiceRow: ColumnLayout {
        id: serviceRow

        required property string title
        required property string fallback
        required property var providerData
        required property bool last

        readonly property var limits: serviceRow.providerData && Array.isArray(serviceRow.providerData.limits) ? serviceRow.providerData.limits : []
        readonly property string plan: String(serviceRow.providerData?.subscription || serviceRow.fallback)
        readonly property string error: String(serviceRow.providerData?.error || "")
        readonly property string status: {
            if (serviceRow.error)
                return serviceRow.error;
            if (serviceRow.limits.length === 0)
                return usageProc.running ? qsTr("Refreshing...") : qsTr("No usage data");
            return "";
        }

        Layout.fillWidth: true
        Layout.topMargin: Tokens.spacing.medium / 2
        Layout.bottomMargin: serviceRow.last ? Tokens.spacing.medium / 2 : 0
        spacing: Tokens.spacing.medium / 2

        RowLayout {
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.spacing.medium
            Layout.rightMargin: Tokens.spacing.medium
            spacing: Tokens.spacing.medium

            StyledText {
                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: serviceRow.title
                font.pointSize: Tokens.font.body.small.pointSize * 0.83
                font.weight: 600
                color: Colours.palette.m3primary
                elide: Text.ElideRight
            }

            StyledText {
                visible: serviceRow.plan.length > 0
                text: serviceRow.plan.toUpperCase()
                font.pointSize: Tokens.font.body.small.pointSize * 0.83
                font.family: Tokens.font.mono.medium.family
                font.weight: 500
                color: Colours.palette.m3secondary
            }
        }

        Repeater {
            model: serviceRow.limits

            delegate: LimitRow {
                required property var modelData

                Layout.leftMargin: Tokens.spacing.medium
                Layout.rightMargin: Tokens.spacing.medium
                limit: modelData
            }
        }

        RowLayout {
            visible: serviceRow.status.length > 0
            Layout.fillWidth: true
            Layout.leftMargin: Tokens.spacing.medium
            Layout.rightMargin: Tokens.spacing.medium
            spacing: Tokens.spacing.medium

            MaterialIcon {
                text: serviceRow.error ? "error_outline" : "horizontal_rule"
                font.pointSize: Tokens.font.body.small.pointSize * 0.83
                color: serviceRow.error ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
            }

            StyledText {
                id: statusLabel

                Layout.fillWidth: true
                Layout.minimumWidth: 0
                text: serviceRow.status
                font.pointSize: Tokens.font.body.small.pointSize * 0.83
                color: serviceRow.error ? Colours.palette.m3error : Colours.palette.m3onSurfaceVariant
                elide: Text.ElideRight

                // upstream removed the Tooltip control in v2.3; native attached ToolTip instead
                ToolTip.text: statusLabel.text
                ToolTip.visible: statusHover.hovered
                ToolTip.delay: 400

                HoverHandler {
                    id: statusHover
                }
            }
        }

        StyledRect {
            visible: !serviceRow.last
            Layout.fillWidth: true
            Layout.topMargin: Tokens.spacing.medium / 2
            implicitHeight: 1
            color: Qt.alpha(Colours.palette.m3onSurfaceVariant, 0.16)
        }
    }


    ServiceRow {
        title: qsTr("Codex / ChatGPT")
        fallback: ""
        providerData: root.codexData
        last: false
    }

    ServiceRow {
        title: qsTr("Z.AI Coding")
        fallback: ""
        providerData: root.zaiData
        last: false
    }

    ServiceRow {
        title: qsTr("OpenCode Go")
        fallback: ""
        providerData: root.openCodeData
        last: false
    }

    ServiceRow {
        title: qsTr("Alibaba Token Plan")
        fallback: ""
        providerData: root.alibabaData
        last: false
    }

    ServiceRow {
        title: qsTr("DeepSeek")
        fallback: ""
        providerData: root.deepseekData
        last: true
    }
}
