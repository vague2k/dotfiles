import Quickshell
import Quickshell.Io
import Quickshell.Services.Notifications
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../common"

// notification server, with popups in the top right of every screen
Scope {
    id: root

    property bool doNotDisturb: false
    // notification under the mouse. its countdown pauses on every screen.
    property var hovered: null

    NotificationServer {
        id: server
        actionsSupported: true
        bodySupported: true
        imageSupported: true
        keepOnReload: false

        onNotification: notification => {
            if (root.doNotDisturb || !(notification.appName || notification.summary || notification.body || notification.image))
                return;
            // show at most 5. the new one isn't in the list yet.
            const shown = trackedNotifications.values;
            if (shown.length >= 5)
                shown[0].dismiss();
            notification.tracked = true;
        }
    }

    IpcHandler {
        target: "notifications"

        function dismiss_all(): void {
            for (const notification of Array.from(server.trackedNotifications.values))
                notification.dismiss();
        }

        function dnd_toggle(): void {
            root.doNotDisturb = !root.doNotDisturb;
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            required property var modelData

            screen: modelData
            visible: server.trackedNotifications.values.length > 0
            focusable: false
            color: "transparent"
            exclusionMode: ExclusionMode.Ignore
            WlrLayershell.layer: WlrLayer.Overlay
            WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
            WlrLayershell.namespace: "quickshell-notifications"
            implicitWidth: 380
            implicitHeight: column.implicitHeight + 20

            anchors {
                top: true
                right: true
            }

            ColumnLayout {
                id: column
                anchors.top: parent.top
                anchors.right: parent.right
                anchors.margins: 10
                width: 360
                spacing: 8

                Repeater {
                    // newest on top
                    model: ScriptModel {
                        values: Array.from(server.trackedNotifications.values).reverse()
                    }

                    Rectangle {
                        id: card
                        required property var modelData
                        readonly property bool critical: modelData.urgency === NotificationUrgency.Critical
                        readonly property color accent: critical ? Theme.accentRed : modelData.urgency === NotificationUrgency.Low ? Theme.textMuted : Theme.accentPrimary
                        // the app's desktop entry icon, else the icon it sent
                        readonly property string icon: [DesktopEntries.heuristicLookup(modelData.appName)?.icon, modelData.appIcon].find(name => name && (name.includes("/") || Quickshell.hasThemeIcon(name))) ?? ""
                        // countdown to expiry, 1 to 0
                        property real remaining: 1

                        Layout.fillWidth: true
                        implicitHeight: content.implicitHeight + 24
                        color: Theme.bgBase
                        border.color: modelData.urgency === NotificationUrgency.Normal ? Theme.bgBorder : accent
                        border.width: 1
                        clip: true

                        NumberAnimation on opacity {
                            from: 0
                            to: 1
                            duration: 200
                            easing.type: Easing.OutCubic
                        }

                        // critical notifications stay until dismissed
                        NumberAnimation on remaining {
                            from: 1
                            to: 0
                            duration: card.modelData.expireTimeout > 0 ? card.modelData.expireTimeout : 5000
                            running: !card.critical
                            paused: running && root.hovered === card.modelData
                            onFinished: if (card.modelData?.tracked)
                                card.modelData.expire()
                        }

                        HoverHandler {
                            onHoveredChanged: {
                                if (hovered)
                                    root.hovered = card.modelData;
                                else if (root.hovered === card.modelData)
                                    root.hovered = null;
                            }
                        }

                        // click anywhere below the header to dismiss
                        MouseArea {
                            anchors.fill: parent
                            anchors.topMargin: 30
                            cursorShape: Qt.PointingHandCursor
                            onClicked: card.modelData.dismiss()
                        }

                        ColumnLayout {
                            id: content
                            anchors.fill: parent
                            anchors.margins: Theme.panelPadding
                            spacing: 6

                            RowLayout {
                                Layout.fillWidth: true
                                spacing: 8

                                IconImage {
                                    visible: card.icon !== ""
                                    implicitSize: Theme.iconSize
                                    source: card.icon ? Quickshell.iconPath(card.icon, true) : ""
                                }

                                StyledText {
                                    visible: card.icon === ""
                                    text: card.critical ? "󰀦" : "󰂚"
                                    color: card.accent
                                    font.pixelSize: Theme.iconSize
                                }

                                Heading {
                                    Layout.fillWidth: true
                                    text: card.modelData.appName || "Notification"
                                    color: card.accent
                                    elide: Text.ElideRight
                                }

                                StyledButton {
                                    implicitWidth: Theme.controlHeight
                                    ghost: true
                                    text: "×"
                                    onClicked: card.modelData.dismiss()
                                }
                            }

                            StyledText {
                                Layout.fillWidth: true
                                visible: text !== ""
                                text: card.modelData.summary
                                elide: Text.ElideRight
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: card.modelData.body !== "" || card.modelData.image !== ""
                                spacing: 8

                                StyledText {
                                    Layout.fillWidth: true
                                    visible: text !== ""
                                    text: card.modelData.body
                                    textFormat: Text.PlainText
                                    color: Theme.textSecondary
                                    wrapMode: Text.Wrap
                                    maximumLineCount: 3
                                    elide: Text.ElideRight
                                }

                                Image {
                                    visible: card.modelData.image !== ""
                                    Layout.preferredWidth: 24
                                    Layout.preferredHeight: 24
                                    source: card.modelData.image
                                    sourceSize: Qt.size(24, 24)
                                    fillMode: Image.PreserveAspectCrop
                                    clip: true
                                }
                            }

                            RowLayout {
                                Layout.fillWidth: true
                                visible: card.modelData.actions.length > 0
                                spacing: 6

                                Repeater {
                                    model: card.modelData.actions

                                    StyledButton {
                                        required property var modelData

                                        text: modelData.text
                                        onClicked: modelData.invoke()
                                    }
                                }
                            }

                            // time left before it expires
                            Rectangle {
                                Layout.fillWidth: true
                                Layout.topMargin: 2
                                implicitHeight: 2
                                visible: !card.critical
                                color: Theme.bgBorder

                                Rectangle {
                                    width: parent.width * card.remaining
                                    height: parent.height
                                    color: card.accent
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
