import QtQuick
import QtQuick.Controls

// uppercase text button. the default is outlined in the accent color and fills
// with it on hover or keyboard focus. ghost is borderless and muted.
// icon makes a square button showing a tabler codepoint. hint shows on hover.
Rectangle {
    id: root

    property alias text: label.text
    property int fontSize: Theme.fontSize
    property bool ghost: false
    property bool icon: false
    property string hint: ""
    // ghost only: marks the selected one of a group
    property bool checked: false
    readonly property bool highlighted: enabled && (mouse.containsMouse || activeFocus)

    signal clicked

    implicitWidth: icon ? Theme.controlHeight : label.implicitWidth + 16
    implicitHeight: Theme.controlHeight
    activeFocusOnTab: true
    opacity: enabled ? 1 : 0.3
    color: ghost ? (highlighted || checked ? Theme.bgHover : "transparent") : (highlighted ? Theme.accentPrimary : "transparent")
    border.color: ghost ? "transparent" : Qt.alpha(Theme.accentPrimary, 0.5)
    border.width: 1

    Accessible.role: Accessible.Button
    Accessible.name: hint || text
    Keys.onReturnPressed: clicked()
    Keys.onEnterPressed: clicked()
    Keys.onSpacePressed: clicked()

    StyledText {
        id: label
        anchors.centerIn: parent
        width: Math.min(implicitWidth, root.width - 8)
        elide: Text.ElideRight
        color: {
            if (root.ghost)
                return root.highlighted ? Theme.textPrimary : root.checked ? Theme.accentPrimary : Theme.textSecondary;
            return root.highlighted ? Theme.bgBase : Theme.accentPrimary;
        }
        font.family: root.icon ? Theme.iconFont : Theme.fontFamily
        font.pixelSize: root.icon ? Theme.smallIconSize : root.fontSize
        font.capitalization: Font.AllUppercase
    }

    MouseArea {
        id: mouse
        anchors.fill: parent
        hoverEnabled: true
        cursorShape: Qt.PointingHandCursor
        onClicked: root.clicked()
    }

    // a popup so a clipping parent, like a list, can't cut it off
    Popup {
        visible: root.hint !== "" && mouse.containsMouse
        x: (root.width - width) / 2
        y: -height - 4
        padding: 4
        closePolicy: Popup.NoAutoClose

        background: Rectangle {
            color: Theme.bgBase
            border.color: Theme.bgBorder
            border.width: 1
        }

        contentItem: StyledText {
            text: root.hint
            color: Theme.textSecondary
        }
    }
}
