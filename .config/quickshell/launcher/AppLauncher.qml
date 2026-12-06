import Quickshell
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../common"

// app search on the left, places and power actions on the right
PopupPanel {
    id: root

    readonly property string home: Quickshell.env("HOME")
    property int selectedIndex: -1

    function launch(entry) {
        close();
        entry.execute();
    }

    function run(command) {
        close();
        Quickshell.execDetached(command);
    }

    component PlaceRow: MouseArea {
        property alias text: label.text

        Layout.fillWidth: true
        implicitHeight: Theme.controlHeight - 4
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor

        Rectangle {
            anchors.fill: parent
            visible: parent.containsMouse
            color: Theme.bgHover
        }

        StyledText {
            id: label
            color: parent.containsMouse ? Theme.textPrimary : Theme.textSecondary
            anchors.fill: parent
            anchors.leftMargin: 8
            anchors.rightMargin: 8
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }
    }

    name: "launcher"
    boxWidth: 460
    boxHeight: 550
    onVisibleChanged: if (visible) {
        search.text = "";
        selectedIndex = -1;
        search.forceActiveFocus();
    }

    ScriptModel {
        id: apps
        objectProp: "id"
        values: {
            const query = search.text.trim().toLowerCase();
            return DesktopEntries.applications.values.filter(app => (app.name + " " + app.genericName).toLowerCase().includes(query)).sort((a, b) => a.name.localeCompare(b.name));
        }
    }

    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: Theme.sectionSpacing

        Card {
            Layout.fillHeight: true
            padding: 4

            ListView {
                id: list
                Layout.fillWidth: true
                Layout.fillHeight: true
                clip: true
                model: apps
                currentIndex: root.selectedIndex
                highlightMoveDuration: 0

                highlight: Rectangle {
                    visible: root.selectedIndex >= 0
                    color: Theme.bgHover
                }

                delegate: MouseArea {
                    id: app
                    required property var modelData
                    required property int index

                    width: list.width
                    height: Theme.controlHeight - 4
                    hoverEnabled: true
                    cursorShape: Qt.PointingHandCursor
                    onClicked: root.launch(modelData)
                    onPositionChanged: root.selectedIndex = index

                    RowLayout {
                        anchors.fill: parent
                        anchors.leftMargin: 8
                        anchors.rightMargin: 8
                        spacing: Theme.sectionSpacing

                        IconImage {
                            visible: (app.modelData.icon ?? "") !== ""
                            implicitSize: Theme.iconSize
                            source: Quickshell.iconPath(app.modelData.icon ?? "", true)
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: app.modelData.name ?? ""
                            elide: Text.ElideRight
                        }
                    }
                }

                StyledText {
                    anchors.centerIn: parent
                    visible: list.count === 0 && search.text !== ""
                    text: "No applications found"
                    color: Theme.textMuted
                }
            }
        }

        Card {
            Layout.fillWidth: false
            Layout.preferredWidth: 140
            Layout.fillHeight: true
            padding: 4

            ColumnLayout {
                Layout.fillWidth: true
                Layout.fillHeight: true
                spacing: 0

                // label, then the command to run
                Repeater {
                    model: [
                        ["Home", "xdg-open", root.home],
                        ["Documents", "xdg-open", root.home + "/Documents"],
                        ["Pictures", "xdg-open", root.home + "/Pictures"],
                        ["Downloads", "xdg-open", root.home + "/Downloads"],
                        ["Music", "xdg-open", root.home + "/Music"],
                        ["Videos", "xdg-open", root.home + "/Videos"],
                        ["Desktop", "xdg-open", root.home + "/Desktop"],
                        ["This PC", "xdg-open", "/"],
                        ["Terminal", "ghostty"]
                    ]

                    PlaceRow {
                        required property var modelData

                        text: modelData[0]
                        onClicked: root.run(modelData.slice(1))
                    }
                }

                Item {
                    Layout.fillHeight: true
                }

                PlaceRow {
                    text: "Gaming Mode"
                    onClicked: root.run([root.home + "/.local/bin/gaming-mode"])
                }

                Separator {
                    Layout.topMargin: Theme.spacing
                    Layout.bottomMargin: Theme.spacing
                }

                PlaceRow {
                    text: "Log out"
                    onClicked: root.run(["hyprctl", "dispatch", "hl.dsp.exit()"])
                }

                // boots the EAC entry once, the next reboot goes back to limine.
                // pkexec refuses to run once its parent exits, so bash waits on it
                PlaceRow {
                    text: "Restart (EAC)"
                    onClicked: root.run(["bash", "-c", "pkexec /usr/sbin/eac-setup boot || notify-send 'Restart (EAC)' 'eac-setup boot failed or was cancelled'"])
                }

                PlaceRow {
                    text: "Restart"
                    onClicked: root.run(["systemctl", "reboot"])
                }

                PlaceRow {
                    text: "Shut down"
                    onClicked: root.run(["systemctl", "poweroff"])
                }
            }
        }
    }

    Separator {}

    StyledTextField {
        id: search
        Layout.fillWidth: true
        placeholderText: "Search applications"
        onTextChanged: root.selectedIndex = text === "" ? -1 : 0

        Keys.onPressed: event => {
            if (event.key === Qt.Key_Down || event.key === Qt.Key_Tab)
                root.selectedIndex = Math.min(root.selectedIndex + 1, list.count - 1);
            else if (event.key === Qt.Key_Up)
                root.selectedIndex = Math.max(root.selectedIndex - 1, 0);
            else if ((event.key === Qt.Key_Return || event.key === Qt.Key_Enter) && root.selectedIndex >= 0)
                root.launch(apps.values[root.selectedIndex]);
            else
                return;
            event.accepted = true;
            list.positionViewAtIndex(root.selectedIndex, ListView.Contain);
        }
    }
}
