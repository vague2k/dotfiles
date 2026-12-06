import QtQuick
import QtQuick.Layouts

// bordered box with an optional heading. children go in a column under it.
Rectangle {
    id: root

    property string title: ""
    property int padding: Theme.panelPadding
    default property alias content: column.data

    Layout.fillWidth: true
    implicitHeight: column.implicitHeight + padding * 2
    color: "transparent"
    border.color: Theme.bgBorder
    border.width: 1

    ColumnLayout {
        id: column
        anchors.fill: parent
        anchors.margins: root.padding
        spacing: Theme.sectionSpacing

        Heading {
            visible: root.title !== ""
            Layout.fillWidth: true
            text: root.title
        }
    }
}
