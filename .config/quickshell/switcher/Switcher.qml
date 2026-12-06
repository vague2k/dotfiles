import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts
import "../common"

// windows-style alt+tab. hyprland sends custom `switcher:*` events from a
// submap (keybinds.lua) so the overlay never grabs keyboard focus. panels and
// tiles stay alive via ScriptModel with pre-captured thumbnails, so opening
// draws cached frames immediately with no animations or layout jump.
Scope {
    id: root

    readonly property int tileWidth: 240
    readonly property int thumbHeight: Math.round((tileWidth - 12) * 9 / 16)

    // window addresses, most recently focused first
    property var history: []
    // snapshot of windows while the switcher is open so tiles don't shuffle
    property var frozenOrder: []
    property int index: 0
    property bool active: false
    property int navColumns: 1
    property string lastActiveAddress: ""

    signal captureVisible
    signal captureAddress(string address)

    function track(window) {
        if (!window)
            return;
        const prev = lastActiveAddress;
        lastActiveAddress = window.address;
        history = [window.address].concat(history.filter(address => address !== window.address));
        // refresh the window we just left and the one we focused so thumbnails stay warm
        if (prev && prev !== window.address)
            captureAddress(prev);
        captureAddress(window.address);
    }

    function sortedWindows() {
        // touch history explicitly so QML binds to it even when fewer than 2 windows exist
        const hist = root.history;
        const activeAddr = Hyprland.activeToplevel?.address ?? "";
        return Hyprland.toplevels.values
            .filter(window => window.workspace?.id > 0 && window.wayland)
            .sort((a, b) => {
                if (a.address === activeAddr)
                    return -1;
                if (b.address === activeAddr)
                    return 1;
                const ia = hist.indexOf(a.address);
                const ib = hist.indexOf(b.address);
                const ra = ia < 0 ? hist.length + (a.lastIpcObject?.focusHistoryID ?? 999) : ia;
                const rb = ib < 0 ? hist.length + (b.lastIpcObject?.focusHistoryID ?? 999) : ib;
                return ra - rb;
            });
    }

    function columnsFor(screenWidth, count) {
        return Math.max(1, Math.min(count, Math.floor((screenWidth - 64) / (tileWidth + Theme.sectionSpacing))));
    }

    function step(dir) {
        if (!active) {
            const current = sortedWindows();
            if (current.length === 0) {
                Hyprland.dispatch('hl.dsp.submap("reset")');
                return;
            }
            frozenOrder = current;
            const focusedScreen = Quickshell.screens.find(s => s.name === Hyprland.focusedMonitor?.name) ?? Quickshell.screens[0];
            navColumns = columnsFor(focusedScreen?.width ?? 1920, frozenOrder.length);
            index = dir > 0 ? Math.min(1, frozenOrder.length - 1) : frozenOrder.length - 1;
            active = true;
            captureVisible();
            return;
        }
        if (frozenOrder.length === 0)
            return;
        index = (index + dir + frozenOrder.length) % frozenOrder.length;
    }

    function moveRow(delta) {
        if (!active || frozenOrder.length === 0)
            return;
        index = Math.max(0, Math.min(frozenOrder.length - 1, index + delta * navColumns));
    }

    function commit() {
        if (!active)
            return;
        const window = frozenOrder[index];
        captureVisible();
        active = false;
        Hyprland.dispatch('hl.dsp.submap("reset")');
        window?.wayland?.activate();
    }

    function cancel() {
        if (!active)
            return;
        active = false;
        Hyprland.dispatch('hl.dsp.submap("reset")');
    }

    // closes the window but keeps switching, like delete in windows
    function closeAt(i) {
        const window = frozenOrder[i];
        if (!window)
            return;
        window.wayland?.close();
        frozenOrder = frozenOrder.filter(w => w !== window);
        if (frozenOrder.length === 0) {
            cancel();
        } else {
            index = Math.min(index, frozenOrder.length - 1);
            postCloseCapture.restart();
        }
    }

    Timer {
        id: postCloseCapture
        interval: 80
        onTriggered: root.captureVisible()
    }

    ScriptModel {
        id: windowModel
        objectProp: "address"
        values: root.active ? root.frozenOrder : root.sortedWindows()
    }

    Connections {
        target: Hyprland

        function onActiveToplevelChanged() {
            if (root.active)
                root.cancel();
            root.track(Hyprland.activeToplevel);
        }

        function onFocusedWorkspaceChanged() {
            root.captureVisible();
        }

        function onRawEvent(event) {
            if (event.name !== "custom" || !event.data.startsWith("switcher:"))
                return;
            const action = event.data.slice(9);
            if (action === "next" || action === "right")
                root.step(1);
            else if (action === "prev" || action === "left")
                root.step(-1);
            else if (action === "down")
                root.moveRow(1);
            else if (action === "up")
                root.moveRow(-1);
            else if (action === "commit")
                root.commit();
            else if (action === "cancel")
                root.cancel();
            else if (action === "close")
                root.closeAt(root.index);
        }
    }

    Component.onCompleted: {
        Hyprland.refreshToplevels();
        track(Hyprland.activeToplevel);
    }

    // one persistent overlay per screen so tiles and thumbnails stay warm
    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: panel

            required property var modelData

            screen: modelData
            visible: true
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "quickshell-switcher"

            implicitWidth: Math.max(1, box.width)
            implicitHeight: Math.max(1, box.height)

            // empty mask when idle so all pointer input goes to windows below
            mask: Region {
                item: root.active ? box : null
            }

            Rectangle {
                id: box

                readonly property int columns: root.columnsFor(panel.modelData.width, windowModel.values.length)
                // track last pointer pos so a stationary cursor under the overlay on open
                // doesn't hijack keyboard selection via synthetic pointer-enter events
                property real hoverX: -1
                property real hoverY: -1

                opacity: root.active ? 1 : 0
                width: grid.implicitWidth + Theme.panelPadding * 2
                height: grid.implicitHeight + Theme.panelPadding * 2
                color: Theme.bgBase
                border.color: Theme.bgBorder
                border.width: 1

                Connections {
                    target: root
                    function onActiveChanged() {
                        box.hoverX = -1;
                        box.hoverY = -1;
                    }
                }

                GridLayout {
                    id: grid
                    anchors.centerIn: parent
                    columns: box.columns
                    rowSpacing: Theme.sectionSpacing
                    columnSpacing: Theme.sectionSpacing

                    Repeater {
                        model: windowModel

                        Rectangle {
                            id: tile

                            required property var modelData
                            required property int index
                            readonly property var entry: DesktopEntries.heuristicLookup(modelData.wayland?.appId || modelData.lastIpcObject?.class || "")
                            readonly property bool selected: index === root.index

                            Layout.row: Math.floor(index / box.columns)
                            Layout.column: index % box.columns
                            implicitWidth: root.tileWidth
                            implicitHeight: column.implicitHeight + 12
                            color: selected ? Theme.bgHover : "transparent"
                            border.color: selected ? Theme.accentPrimary : Theme.bgBorder
                            border.width: 1

                            MouseArea {
                                id: mouse
                                anchors.fill: parent
                                enabled: root.active
                                hoverEnabled: true
                                cursorShape: Qt.PointingHandCursor
                                acceptedButtons: Qt.LeftButton | Qt.MiddleButton
                                onPositionChanged: event => {
                                    if (!root.active)
                                        return;
                                    const pos = mapToItem(box, event.x, event.y);
                                    if (box.hoverX < 0) {
                                        box.hoverX = pos.x;
                                        box.hoverY = pos.y;
                                        return;
                                    }
                                    if (Math.abs(pos.x - box.hoverX) > 2 || Math.abs(pos.y - box.hoverY) > 2) {
                                        box.hoverX = pos.x;
                                        box.hoverY = pos.y;
                                        root.index = tile.index;
                                    }
                                }
                                onClicked: event => {
                                    if (event.button === Qt.MiddleButton) {
                                        root.closeAt(tile.index);
                                    } else {
                                        root.index = tile.index;
                                        root.commit();
                                    }
                                }
                            }

                            ColumnLayout {
                                id: column
                                anchors.fill: parent
                                anchors.margins: 6
                                spacing: 6

                                RowLayout {
                                    Layout.fillWidth: true
                                    spacing: Theme.spacing

                                    Image {
                                        id: icon
                                        Layout.preferredWidth: Theme.iconSize
                                        Layout.preferredHeight: Theme.iconSize
                                        source: Quickshell.iconPath(tile.entry?.icon || "", true)
                                        fillMode: Image.PreserveAspectFit
                                        visible: status === Image.Ready
                                    }

                                    StyledText {
                                        Layout.fillWidth: true
                                        text: tile.modelData.title || tile.entry?.name || "Window"
                                        color: tile.selected ? Theme.accentPrimary : Theme.textSecondary
                                        elide: Text.ElideRight
                                    }
                                }

                                Item {
                                    Layout.fillWidth: true
                                    Layout.preferredHeight: root.thumbHeight

                                    ScreencopyView {
                                        id: thumb
                                        anchors.centerIn: parent
                                        constraintSize: Qt.size(parent.width, parent.height)
                                        captureSource: tile.modelData.wayland
                                        live: false
                                        paintCursor: false

                                        function refresh() {
                                            if (captureSource && (tile.modelData.workspace?.active || !hasContent))
                                                captureFrame();
                                        }

                                        Component.onCompleted: initialCapture.restart()
                                        onCaptureSourceChanged: if (captureSource) initialCapture.restart()

                                        Timer {
                                            id: initialCapture
                                            interval: 150
                                            onTriggered: thumb.refresh()
                                        }
                                    }

                                    Connections {
                                        target: root
                                        function onCaptureVisible() {
                                            thumb.refresh();
                                        }
                                        function onCaptureAddress(address) {
                                            if (tile.modelData.address === address)
                                                thumb.refresh();
                                        }
                                    }

                                    // fallback when a window has never been captured
                                    Image {
                                        anchors.centerIn: parent
                                        width: 48
                                        height: 48
                                        visible: !thumb.hasContent
                                        source: icon.source
                                        fillMode: Image.PreserveAspectFit
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
