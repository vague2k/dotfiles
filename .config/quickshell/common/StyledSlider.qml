import QtQuick
import QtQuick.Controls

// thin accent track with a block handle
Slider {
    id: root

    implicitHeight: 22
    hoverEnabled: true
    activeFocusOnTab: false

    background: Rectangle {
        x: root.leftPadding
        y: (root.height - height) / 2
        width: root.availableWidth
        height: 4
        color: Theme.bgBorder

        Rectangle {
            width: root.visualPosition * parent.width
            height: parent.height
            color: Theme.accentPrimary
        }
    }

    handle: Rectangle {
        x: root.leftPadding + root.visualPosition * (root.availableWidth - width)
        y: (root.height - height) / 2
        width: 6
        height: 16
        color: root.pressed || root.hovered ? Theme.textPrimary : Theme.accentPrimary
    }
}
