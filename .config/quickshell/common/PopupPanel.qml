import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtQuick.Layouts

// full-screen overlay holding one box above the bar. children go into a
// ColumnLayout in the box. open it with Panels.toggle(name) or
// `qs ipc call <name> toggle`. clicking outside or escape closes it.
PanelWindow {
    id: root

    required property string name
    property string title: ""
    property bool alignRight: false
    property int boxWidth: 400
    property int boxHeight: 500
    default property alias content: column.data

    function close() {
        if (Panels.open === name)
            Panels.open = "";
    }

    visible: Panels.open === name
    focusable: true
    color: "transparent"
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
    WlrLayershell.namespace: "quickshell-" + name

    anchors {
        top: true
        bottom: true
        left: true
        right: true
    }

    IpcHandler {
        target: root.name

        function toggle(): void {
            Panels.toggle(root.name);
        }
    }

    HyprlandFocusGrab {
        windows: [root]
        active: root.visible
        onCleared: root.close()
    }

    MouseArea {
        anchors.fill: parent
        onClicked: root.close()
    }

    Rectangle {
        x: root.alignRight ? parent.width - width - 4 : 4
        y: parent.height - height - 36
        width: root.boxWidth
        height: root.boxHeight
        color: Theme.bgBase
        border.color: Theme.bgBorder
        border.width: 1
        focus: true
        Keys.onEscapePressed: root.close()

        // keep clicks inside the box from closing the panel
        MouseArea {
            anchors.fill: parent
        }

        ColumnLayout {
            id: column
            anchors.fill: parent
            anchors.margins: Theme.panelPadding
            spacing: Theme.sectionSpacing

            Item {
                visible: root.title !== ""
                Layout.fillWidth: true
                implicitHeight: Theme.controlHeight

                Heading {
                    anchors.verticalCenter: parent.verticalCenter
                    text: root.title
                }

                StyledButton {
                    anchors.right: parent.right
                    implicitWidth: Theme.controlHeight
                    ghost: true
                    text: "×"
                    onClicked: root.close()
                }
            }

            Separator {
                visible: root.title !== ""
            }
        }
    }
}
