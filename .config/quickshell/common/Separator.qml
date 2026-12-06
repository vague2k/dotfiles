import QtQuick
import QtQuick.Layouts

// 1px line. horizontal fills the layout's width, vertical is 20px tall.
Rectangle {
    property bool vertical: false

    implicitWidth: 1
    implicitHeight: vertical ? 22 : 1
    Layout.fillWidth: !vertical
    color: Theme.bgBorder
}
