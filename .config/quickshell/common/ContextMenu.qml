import QtQuick
import QtQuick.Controls

// right click menu. fill it with ContextMenuItems and open it with popup(),
// which places it at the mouse.
Menu {
    width: 180
    padding: 1

    background: Rectangle {
        color: Theme.bgBase
        border.color: Theme.bgBorder
        border.width: 1
    }
}
