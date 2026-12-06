import Quickshell
import Quickshell.Io
import QtQuick
import QtQuick.Layouts
import "../common"

// images in ~/Pictures. picking one runs set.sh, which sets the wallpaper and
// regenerates every theme from it.
PopupPanel {
    id: root

    readonly property string directory: Quickshell.env("HOME") + "/Pictures"
    property var wallpapers: []
    readonly property var matches: wallpapers.filter(path => path.split("/").pop().toLowerCase().includes(search.text.trim().toLowerCase()))

    function select(path) {
        Theme.apply(path, Theme.scheme);
    }

    // focus a grid tile, or skip to the given item when the grid is empty
    function focusTile(index, fallback, reason) {
        if (!grid.count) {
            fallback.forceActiveFocus(reason);
            return;
        }
        grid.currentIndex = index;
        grid.forceActiveFocus(reason);
    }

    name: "wallpaper"
    title: "Wallpapers"
    boxWidth: 600
    boxHeight: 520
    onVisibleChanged: if (visible) {
        scanner.running = true;
        search.text = "";
        grid.currentIndex = 0;
        Qt.callLater(() => search.forceActiveFocus());
    }

    Process {
        id: scanner
        command: ["find", root.directory, "-maxdepth", "1", "-type", "f", "-iregex", ".*\\.\\(jpg\\|jpeg\\|png\\|webp\\|bmp\\|gif\\|avif\\)"]
        stdout: StdioCollector {
            onStreamFinished: root.wallpapers = text.split("\n").filter(path => path !== "").sort((a, b) => a.localeCompare(b))
        }
    }

    StyledText {
        Layout.fillWidth: true
        text: root.directory
        elide: Text.ElideMiddle
        color: Theme.textSecondary
    }

    RowLayout {
        Layout.fillWidth: true
        spacing: Theme.sectionSpacing

        StyledTextField {
            id: search
            Layout.fillWidth: true
            placeholderText: "Search wallpapers"
            // tab order loops: search, scheme, refresh, then each tile
            KeyNavigation.tab: scheme
            Keys.onBacktabPressed: root.focusTile(grid.count - 1, refresh, Qt.BacktabFocusReason)
            Keys.onDownPressed: if (grid.count)
                grid.forceActiveFocus()
            onAccepted: if (root.matches.length)
                root.select(root.matches[0])
        }

        StyledComboBox {
            id: scheme
            Layout.preferredWidth: 190
            KeyNavigation.tab: refresh
            KeyNavigation.backtab: search
            model: Theme.schemes
            currentIndex: Theme.schemes.findIndex(label => Theme.schemeValue(label) === Theme.scheme)
            onActivated: index => Theme.apply(Theme.wallpaper, Theme.schemeValue(Theme.schemes[index]))
        }

        StyledButton {
            id: refresh
            KeyNavigation.backtab: scheme
            Keys.onTabPressed: root.focusTile(0, search, Qt.TabFocusReason)
            icon: true
            // refresh
            text: "\ueb13"
            onClicked: scanner.running = true
        }
    }

    GridView {
        id: grid
        Layout.fillWidth: true
        Layout.fillHeight: true
        clip: true
        cellWidth: Math.floor(width / 3)
        cellHeight: 112
        model: root.matches
        keyNavigationWraps: true
        activeFocusOnTab: true
        onCurrentIndexChanged: if (activeFocus && currentIndex >= 0)
            positionViewAtIndex(currentIndex, GridView.Contain)
        Keys.onPressed: event => {
            if ([Qt.Key_Return, Qt.Key_Enter, Qt.Key_Space].includes(event.key) && currentItem) {
                root.select(currentItem.modelData);
                event.accepted = true;
            } else if (event.key === Qt.Key_Tab) {
                // tab steps through every tile, then back to search.
                // KeyNavigation doesn't fire here, the grid eats tab.
                if (currentIndex < count - 1)
                    currentIndex++;
                else
                    search.forceActiveFocus(Qt.TabFocusReason);
                event.accepted = true;
            } else if (event.key === Qt.Key_Backtab) {
                if (currentIndex > 0)
                    currentIndex--;
                else
                    refresh.forceActiveFocus(Qt.BacktabFocusReason);
                event.accepted = true;
            } else if (event.key === Qt.Key_Up && currentIndex < Math.floor(width / cellWidth)) {
                // up from the top row goes back to the search field
                search.forceActiveFocus();
                event.accepted = true;
            }
        }

        delegate: Item {
            id: tile
            required property string modelData
            required property int index
            readonly property bool current: modelData === Theme.wallpaper
            // keyboard focus, styled like a hovered list item
            readonly property bool focused: GridView.isCurrentItem && grid.activeFocus

            width: grid.cellWidth
            height: grid.cellHeight

            Rectangle {
                anchors.fill: parent
                anchors.margins: Theme.spacing
                color: tile.focused || hover.hovered ? Theme.bgHover : "transparent"
                border.width: 1
                border.color: tile.current ? Theme.accentPrimary : tile.focused || hover.hovered ? Theme.bgBorderStrong : Theme.bgBorder

                HoverHandler {
                    id: hover
                }

                Image {
                    anchors.fill: parent
                    anchors.margins: 3
                    anchors.bottomMargin: 23
                    source: "file://" + encodeURI(tile.modelData)
                    fillMode: Image.PreserveAspectCrop
                    asynchronous: true
                    sourceSize.width: 240
                    sourceSize.height: 160
                    clip: true
                }

                StyledText {
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.bottom: parent.bottom
                    anchors.margins: 4
                    text: tile.modelData.split("/").pop()
                    color: tile.current ? Theme.accentPrimary : Theme.textPrimary
                    elide: Text.ElideMiddle
                }

                MouseArea {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: {
                        grid.currentIndex = tile.index;
                        root.select(tile.modelData);
                    }
                }
            }
        }

        StyledText {
            anchors.centerIn: parent
            width: grid.width - 24
            visible: grid.count === 0
            horizontalAlignment: Text.AlignHCenter
            wrapMode: Text.WordWrap
            text: root.wallpapers.length ? "No matching wallpapers" : "No images found in " + root.directory
            color: Theme.textMuted
        }
    }

    StyledText {
        Layout.fillWidth: true
        visible: text !== ""
        text: Theme.error
        color: Theme.accentRed
    }
}
