import QtQuick
import QtQuick.Controls

// one ContextMenu entry. hidden entries take no space.
MenuItem {
    id: root

    property color textColor: Theme.textPrimary

    height: visible ? Theme.controlHeight - 2 : 0
    leftPadding: 8
    rightPadding: 8

    contentItem: StyledText {
        text: root.text
        color: root.textColor
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    background: Rectangle {
        color: root.highlighted ? Theme.bgHover : "transparent"
    }
}
