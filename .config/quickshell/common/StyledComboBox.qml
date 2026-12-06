import QtQuick
import QtQuick.Controls

// outlined like a text field. the open list marks the current item in the
// accent color and the hovered one with a fill.
ComboBox {
    id: root

    implicitHeight: Theme.controlHeight
    leftPadding: 4
    rightPadding: 26
    spacing: 0
    hoverEnabled: true
    font.family: Theme.fontFamily
    font.pixelSize: Theme.fontSize

    background: Rectangle {
        color: root.hovered ? Theme.bgHover : "transparent"
        border.width: 1
        border.color: root.activeFocus || root.popup.visible ? Theme.accentPrimary : Theme.bgBorder
    }

    contentItem: StyledText {
        leftPadding: root.leftPadding
        rightPadding: root.rightPadding
        text: root.displayText
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
    }

    indicator: StyledText {
        x: root.width - width - 8
        anchors.verticalCenter: parent.verticalCenter
        text: ""
        color: Theme.textSecondary
    }

    delegate: ItemDelegate {
        required property int index

        width: root.popup.width
        height: Theme.controlHeight - 4

        contentItem: StyledText {
            leftPadding: 8
            rightPadding: 8
            text: root.textAt(index)
            color: root.currentIndex === index ? Theme.accentPrimary : Theme.textPrimary
            verticalAlignment: Text.AlignVCenter
            elide: Text.ElideRight
        }

        background: Rectangle {
            color: root.highlightedIndex === index ? Theme.bgHover : "transparent"
        }
    }

    popup: Popup {
        y: root.height
        width: root.width
        implicitHeight: Math.min(contentItem.implicitHeight + 2, 240)
        padding: 1

        contentItem: ListView {
            clip: true
            implicitHeight: contentHeight
            model: root.popup.visible ? root.delegateModel : null
            currentIndex: root.highlightedIndex
            ScrollIndicator.vertical: ScrollIndicator {}
        }

        background: Rectangle {
            color: Theme.bgBase
            border.width: 1
            border.color: Theme.bgBorder
        }
    }
}
