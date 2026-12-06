import Quickshell
import Quickshell.Hyprland
import Quickshell.Wayland
import QtQuick
import "../common"

// a tab per window on this screen, with a live preview of the hovered one
Row {
    id: root

    required property var screen
    property int maxWidth: 800
    property Item hovered: null

    readonly property var monitor: Hyprland.monitorFor(screen)
    // by workspace, then address so tabs on one workspace don't shuffle on updates
    readonly property var windows: Hyprland.toplevels.values.filter(window => window.monitor?.name === monitor?.name && window.workspace?.id > 0).sort((a, b) => a.workspace.id - b.workspace.id || (a.address < b.address ? -1 : a.address > b.address ? 1 : 0))
    readonly property int tabWidth: Math.min(220, Math.max(0, Math.floor((maxWidth - Math.max(0, windows.length - 1) * spacing) / Math.max(1, windows.length))))

    spacing: 1

    Repeater {
        model: root.windows

        Rectangle {
            id: tab
            required property var modelData
            readonly property var entry: DesktopEntries.heuristicLookup(modelData?.wayland?.appId || modelData?.lastIpcObject?.class || "")

            width: root.tabWidth
            implicitHeight: Theme.controlHeight
            // the focused window is marked like the current page in a nav bar
            color: mouse.containsMouse ? Theme.bgHover : "transparent"
            border.color: modelData.activated ? Qt.alpha(Theme.accentPrimary, 0.5) : Theme.bgBorder
            border.width: 1

            // a window can close while hovered, drop the stale reference
            Component.onDestruction: if (root.hovered === tab)
                root.hovered = null

            Row {
                anchors.verticalCenter: parent.verticalCenter
                x: 8
                width: tab.width - 20
                spacing: Theme.spacing

                Image {
                    id: icon
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.iconSize
                    height: Theme.iconSize
                    source: Quickshell.iconPath(tab.entry?.icon || "", true)
                    fillMode: Image.PreserveAspectFit
                    // no icon, no reserved space
                    visible: status === Image.Ready
                }

                StyledText {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width - (icon.visible ? icon.width + parent.spacing : 0)
                    text: tab.modelData.title || tab.entry?.name || tab.modelData.wayland?.appId || tab.modelData.lastIpcObject?.class || "App"
                    color: tab.modelData.activated ? Theme.accentPrimary : mouse.containsMouse ? Theme.textPrimary : Theme.textSecondary
                    elide: Text.ElideRight
                }
            }

            MouseArea {
                id: mouse
                anchors.fill: parent
                hoverEnabled: true
                cursorShape: Qt.PointingHandCursor
                onContainsMouseChanged: {
                    if (containsMouse)
                        root.hovered = tab;
                    else if (root.hovered === tab)
                        root.hovered = null;
                }
                onClicked: {
                    const window = tab.modelData;
                    if (!window.wayland)
                        Hyprland.dispatch("focuswindow address:" + window.address);
                    else if (window.activated)
                        window.wayland.minimized = true;
                    else
                        window.wayland.activate();
                }
            }
        }
    }

    PanelWindow {
        id: preview

        screen: root.screen
        visible: root.hovered !== null
        color: "transparent"
        focusable: false
        implicitHeight: 166
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        anchors {
            bottom: true
            left: true
            right: true
        }

        margins {
            bottom: 32
        }

        Rectangle {
            readonly property real centerX: root.hovered ? root.hovered.mapToItem(null, 0, 0).x + root.hovered.width / 2 : 0

            // centered on the hovered tab, kept on screen
            x: Math.max(0, Math.min(preview.width - width, centerX - width / 2))
            anchors.bottom: parent.bottom
            anchors.bottomMargin: 4
            width: 288
            height: 162
            color: Theme.bgBase
            border.color: Theme.bgBorder
            border.width: 1

            ScreencopyView {
                anchors.fill: parent
                anchors.margins: 4
                captureSource: root.hovered?.modelData.wayland ?? null
                live: true
                paintCursor: false
            }
        }
    }
}
