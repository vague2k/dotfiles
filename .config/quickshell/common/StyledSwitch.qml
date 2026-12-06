import QtQuick

// on/off switch. the square knob slides right and fills with the accent when on.
// it doesn't flip itself: handle toggled() and update checked from the source.
Rectangle {
    id: root

    property bool checked: false

    signal toggled

    implicitWidth: 44
    implicitHeight: 22
    activeFocusOnTab: true
    color: mouse.containsMouse || activeFocus ? Theme.bgHover : "transparent"
    border.color: checked ? Qt.alpha(Theme.accentPrimary, 0.5) : Theme.bgBorder
    border.width: 1

    Accessible.role: Accessible.CheckBox
    Accessible.checked: checked
    Keys.onSpacePressed: toggled()
    Keys.onReturnPressed: toggled()
    Keys.onEnterPressed: toggled()

    Rectangle {
        x: root.checked ? root.width - width - 3 : 3
        y: 3
        width: root.height - 6
        height: width
        color: root.checked ? Theme.accentPrimary : Theme.textMuted

        Behavior on x {
            NumberAnimation {
                duration: 100
            }
        }
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.toggled()
    }
}
