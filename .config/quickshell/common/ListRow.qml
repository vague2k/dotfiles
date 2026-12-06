import QtQuick
import QtQuick.Layouts

// one bordered row in a list. children go in a row, padded 8px on each side.
// set clickable to get clicked(button) for left and right clicks.
Rectangle {
    id: root

    default property alias content: row.data
    readonly property bool hovered: hover.hovered
    property bool clickable: false

    signal clicked(int button)

    implicitHeight: 36
    color: "transparent"
    border.color: hovered ? Theme.bgBorderStrong : Theme.bgBorder
    border.width: 1

    HoverHandler {
        id: hover
    }

    // under the row, so controls in it still get their own clicks
    MouseArea {
        anchors.fill: parent
        enabled: root.clickable
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        cursorShape: Qt.PointingHandCursor
        onClicked: mouse => root.clicked(mouse.button)
    }

    RowLayout {
        id: row
        anchors.fill: parent
        anchors.leftMargin: 8
        anchors.rightMargin: 6
        spacing: Theme.sectionSpacing
    }
}
