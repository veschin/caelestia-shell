pragma ComponentBehavior: Bound

import QtQuick
import Caelestia
import Caelestia.Config
import qs.components
import qs.components.controls
import qs.services
import qs.modules.launcher.services

Item {
    id: root

    required property ScreenState screenState
    required property var panels
    required property real maxHeight

    readonly property int padding: Tokens.padding.large
    readonly property int rounding: Tokens.rounding.extraLarge

    implicitWidth: listWrapper.width + padding * 2
    implicitHeight: search.height + listWrapper.height + padding + search.anchors.bottomMargin

    Item {
        id: listWrapper

        implicitWidth: list.width
        implicitHeight: list.height + root.padding

        anchors.horizontalCenter: parent.horizontalCenter
        anchors.bottom: search.top
        anchors.bottomMargin: root.padding

        ContentList {
            id: list

            content: root
            screenState: root.screenState
            panels: root.panels
            maxHeight: root.maxHeight - search.implicitHeight - root.padding * 3
            search: search
            padding: root.padding
            rounding: root.rounding
        }
    }

    SearchBar {
        id: search

        objectName: "launcherSearch"

        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        anchors.margins: root.padding
        anchors.bottomMargin: CUtils.clamp(root.padding - Config.border.thickness, 0, root.padding)

        topPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)
        bottomPadding: Math.round((Tokens.padding.medium + Tokens.padding.large) / 2)

        placeholderText: qsTr("Type \"%1\" for commands").arg(GlobalConfig.launcher.actionPrefix)

        onTextChanged: FileBrowser.parseInput(text)

        onAccepted: {
            if (FileBrowser.isActive) {
                const currentItem = list.currentList?.currentItem;
                if (!currentItem)
                    return;
                const entry = currentItem.modelData;

                if (entry.isDir) {
                    FileBrowser.navigateInto(entry.name);
                    text = FileBrowser.rawInput;
                    return;
                }
                if (entry.isImage && FileBrowser.viewMode === "grid") {
                    const images = FileBrowser.imageList();
                    const idx = images.findIndex(e => e.path === entry.path);
                    quickLook.open(images, Math.max(0, idx));
                    return;
                }
                FileBrowser.openFile(entry.path);
                root.screenState.launcher = false;
                return;
            }

            const currentItem = list.currentList?.currentItem;
            if (currentItem) {
                if (list.showWallpapers) {
                    if (Colours.scheme === "dynamic" && currentItem.modelData.path !== Wallpapers.actualCurrent)
                        Wallpapers.previewColourLock = true;
                    Wallpapers.setWallpaper(currentItem.modelData.path);
                    root.screenState.launcher = false;
                } else if (text.startsWith(GlobalConfig.launcher.actionPrefix)) {
                    if (text.startsWith(`${GlobalConfig.launcher.actionPrefix}calc `))
                        currentItem.onClicked();
                    else
                        currentItem.modelData.onClicked(list.currentList);
                } else {
                    Apps.launch(currentItem.modelData);
                    root.screenState.launcher = false;
                }
            }
        }

        Keys.onUpPressed: list.currentList?.decrementCurrentIndex()
        Keys.onDownPressed: list.currentList?.incrementCurrentIndex()

        Keys.onEscapePressed: {
            if (quickLook.active)
                quickLook.close();
            else
                root.screenState.launcher = false;
        }

        Keys.onPressed: event => {
            if (FileBrowser.isActive) {
                if (event.key === Qt.Key_Tab) {
                    const completed = FileBrowser.tabComplete();
                    if (completed)
                        search.text = completed;
                    event.accepted = true;
                    return;
                }

                if (event.key === Qt.Key_Backspace && (event.modifiers & Qt.AltModifier)) {
                    FileBrowser.navigateUp();
                    search.text = FileBrowser.rawInput;
                    event.accepted = true;
                    return;
                }

                if (event.modifiers & Qt.ControlModifier) {
                    if (event.key === Qt.Key_G) {
                        FileBrowser.viewMode = FileBrowser.viewMode === "grid" ? "list" : "grid";
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_I) {
                        FileBrowser.filterMode = FileBrowser.filterMode === "images" ? "all" : "images";
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_C) {
                        const item = list.currentList?.currentItem;
                        if (!item)
                            return;
                        const entry = item.modelData;
                        if (event.modifiers & Qt.ShiftModifier) {
                            const mime = (entry.mimeType ?? "application/octet-stream").replace(/'/g, "'\\''");
                            const path = entry.path.replace(/'/g, "'\\''");
                            Quickshell.execDetached(["sh", "-c", "wl-copy --type '" + mime + "' < '" + path + "'"]);
                        } else {
                            Quickshell.execDetached(["wl-copy", entry.path]);
                        }
                        event.accepted = true;
                        return;
                    }
                    if (event.key === Qt.Key_T) {
                        FileBrowser.openTerminal(FileBrowser.currentDir);
                        root.screenState.launcher = false;
                        event.accepted = true;
                        return;
                    }
                }
            }

            if (!GlobalConfig.launcher.vimKeybinds)
                return;

            if (event.modifiers & Qt.ControlModifier) {
                if (event.key === Qt.Key_J || event.key === Qt.Key_N) {
                    list.currentList?.incrementCurrentIndex();
                    event.accepted = true;
                } else if (event.key === Qt.Key_K || event.key === Qt.Key_P) {
                    list.currentList?.decrementCurrentIndex();
                    event.accepted = true;
                }
            } else if (event.key === Qt.Key_Tab) {
                list.currentList?.incrementCurrentIndex();
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))) {
                list.currentList?.decrementCurrentIndex();
                event.accepted = true;
            }
        }

        Component.onCompleted: forceActiveFocus()

        Connections {
            function onLauncherChanged(): void {
                if (!root.screenState.launcher) {
                    search.text = "";
                    FileBrowser.reset();
                }
            }

            function onSessionChanged(): void {
                if (!root.screenState.session)
                    search.forceActiveFocus();
            }

            target: root.screenState
        }
    }

    QuickLook {
        id: quickLook

        anchors.fill: parent
        searchField: search
        screenState: root.screenState
    }
}
