import QtQuick
import QtQuick.Controls

TextField {
    id: root

    implicitHeight: Theme.controlHeight
    leftPadding: 8
    rightPadding: 8
    color: Theme.textPrimary
    placeholderTextColor: Theme.textMuted
    selectionColor: Theme.accentPrimary
    selectedTextColor: Theme.bgBase
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize

    background: Rectangle {
        color: "transparent"
        border.width: 1
        border.color: root.activeFocus ? Theme.accentPrimary : Theme.bgBorder
    }
}
