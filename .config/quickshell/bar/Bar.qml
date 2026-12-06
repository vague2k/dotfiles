import Quickshell
import Quickshell.Io
import Quickshell.Services.Pipewire
import QtQuick
import QtQuick.Layouts
import "../common"

Scope {
    id: root

    property bool barVisible: true
    // cava bar heights, 0 to 1
    property var levels: []

    // a bar section: its children in a row, padded 6px on each side.
    // clickable ones get the ghost button hover.
    component BarItem: MouseArea {
        id: item
        default property alias content: row.data

        implicitWidth: row.implicitWidth + 12
        implicitHeight: Theme.controlHeight
        cursorShape: Qt.PointingHandCursor

        RowLayout {
            id: row
            anchors.centerIn: parent
            spacing: Theme.spacing
        }
    }

    IpcHandler {
        target: "bar"

        function toggle(): void {
            root.barVisible = !root.barVisible;
        }
    }

    // shared by the bars on every screen
    SystemStats {
        id: stats
    }

    Updates {
        id: updates
    }

    SystemClock {
        id: clock
        precision: SystemClock.Seconds
    }

    Process {
        running: true
        command: ["cava", "-p", Quickshell.shellPath("bar/cava.conf")]
        stdout: SplitParser {
            onRead: line => root.levels = line.split(";").map(value => Number(value) / 1000)
        }
    }

    Variants {
        model: Quickshell.screens

        PanelWindow {
            id: bar
            required property var modelData

            screen: modelData
            visible: root.barVisible
            implicitHeight: 32
            color: Theme.bgBase

            anchors {
                bottom: true
                left: true
                right: true
            }

            Rectangle {
                anchors.fill: parent
                color: "transparent"
                border.color: Theme.bgBorder
                border.width: 1
            }

            RowLayout {
                anchors.left: parent.left
                anchors.leftMargin: Theme.barInset
                anchors.verticalCenter: parent.verticalCenter
                spacing: Theme.spacing

                StyledButton {
                    activeFocusOnTab: false
                    text: "Start"
                    onClicked: Panels.toggle("launcher")
                }

                Separator {
                    vertical: true
                    Layout.leftMargin: Theme.spacing
                }

                BarItem {
                    onClicked: Panels.toggle("wallpaper")

                    Glyph {
                        text: ""
                    }
                }

                BarItem {
                    enabled: !updates.upgrading
                    onClicked: updates.upgrade()

                    Glyph {
                        text: ""
                    }

                    StyledText {
                        text: updates.count
                    }
                }

                Separator {
                    vertical: true
                    Layout.rightMargin: Theme.spacing
                }

                Taskbar {
                    screen: bar.screen
                    maxWidth: Math.max(0, bar.width - x - rightSide.width - 30)
                }
            }

            RowLayout {
                id: rightSide
                anchors.right: parent.right
                anchors.rightMargin: Theme.barInset
                anchors.verticalCenter: parent.verticalCenter
                spacing: 0

                Repeater {
                    model: [
                        {
                            glyph: "勺",
                            label: stats.cpu,
                            usage: stats.cpuUsage
                        },
                        {
                            glyph: "",
                            label: stats.gpu,
                            usage: stats.gpuUsage
                        },
                        {
                            glyph: "",
                            label: stats.ram,
                            usage: stats.ramUsage
                        },
                        {
                            glyph: "",
                            label: stats.disk,
                            usage: stats.diskUsage
                        }
                    ]

                    BarItem {
                        id: stat
                        required property var modelData

                        enabled: false

                        Glyph {
                            text: stat.modelData.glyph
                        }

                        // usage meter
                        Rectangle {
                            implicitWidth: 4
                            implicitHeight: 16
                            color: Theme.bgBorder

                            Rectangle {
                                anchors.bottom: parent.bottom
                                width: parent.width
                                height: parent.height * stat.modelData.usage
                                color: Theme.accentPrimary
                            }
                        }

                        StyledText {
                            text: stat.modelData.label
                        }
                    }
                }

                // visualizer
                BarItem {
                    onClicked: Panels.toggle("audio")
                    Item {
                        implicitWidth: 15 * 6 - 1
                        implicitHeight: 20

                        Repeater {
                            model: 15

                            Rectangle {
                                required property int index

                                x: index * 6
                                anchors.bottom: parent.bottom
                                width: 5
                                height: Math.max(2, (root.levels[index] ?? 0) * 20)
                                color: Theme.accentPrimary
                            }
                        }
                    }
                }

                BarItem {
                    onClicked: Panels.toggle("audio")


                    Glyph {
                        text: Pipewire.defaultAudioSink?.audio?.muted ? "" : ""
                    }

                    StyledText {
                        text: Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100) + "%"
                    }
                }

                BarItem {
                    onClicked: Panels.toggle("bluetooth")

                    Glyph {
                        text: ""
                    }
                }

                Separator {
                    vertical: true
                    Layout.rightMargin: Theme.spacing
                }

                BarItem {
                    enabled: false

                    StyledText {
                        text: Qt.formatDateTime(clock.date, "hh:mm:ss AP\nMMM dd, yyyy")
                        lineHeight: 0.8
                    }
                }
            }
        }
    }
}
