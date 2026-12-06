import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../common"

// default output and input, plus per-app volume
PopupPanel {
    id: root

    readonly property var streams: Pipewire.nodes.values.filter(node => node.audio && node.isStream && node.isSink)

    // device picker, volume and mute for the default output or input
    component DeviceCard: Card {
        id: card

        required property bool output
        readonly property var device: output ? Pipewire.defaultAudioSink : Pipewire.defaultAudioSource
        readonly property var devices: Pipewire.nodes.values.filter(node => node.audio && !node.isStream && node.isSink === output)

        title: output ? "Output" : "Input"

        StyledComboBox {
            Layout.fillWidth: true
            model: card.devices
            textRole: "description"
            currentIndex: card.devices.findIndex(node => node.id === card.device?.id)
            onActivated: index => {
                if (card.output)
                    Pipewire.preferredDefaultAudioSink = card.devices[index];
                else
                    Pipewire.preferredDefaultAudioSource = card.devices[index];
            }
        }

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.spacing

            StyledSlider {
                Layout.fillWidth: true
                value: card.device?.audio?.volume ?? 0
                onMoved: if (card.device?.audio)
                    card.device.audio.volume = value
            }

            StyledText {
                text: Math.round((card.device?.audio?.volume ?? 0) * 100) + "%"
            }

            StyledButton {
                implicitWidth: Theme.controlHeight
                fontSize: Theme.iconSize
                text: card.device?.audio?.muted ? "×" : card.output ? "󰕾" : "󰍬"
                onClicked: if (card.device?.audio)
                    card.device.audio.muted = !card.device.audio.muted
            }
        }
    }

    name: "audio"
    title: "Audio"
    alignRight: true

    // keeps volume and mute state live
    PwObjectTracker {
        objects: [Pipewire.defaultAudioSink, Pipewire.defaultAudioSource].concat(root.streams)
    }

    DeviceCard {
        output: true
    }

    DeviceCard {
        output: false
    }

    Card {
        Layout.fillHeight: true
        title: "Application volumes"

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            model: root.streams
            spacing: Theme.spacing

            delegate: ListRow {
                id: stream
                required property var modelData
                readonly property var props: modelData.properties ?? ({})
                // first desktop entry matching the app's name, binary or icon
                readonly property var entry: [props["application.name"] || modelData.name, props["application.process.binary"], props["application.icon-name"]].map(key => key ? DesktopEntries.heuristicLookup(key) : null).find(found => found) ?? null

                width: list.width

                IconImage {
                    implicitSize: Theme.iconSize
                    source: Quickshell.iconPath(stream.entry?.icon || stream.props["application.icon-name"] || "", true)
                }

                StyledSlider {
                    Layout.fillWidth: true
                    value: stream.modelData.audio?.volume ?? 0
                    onMoved: if (stream.modelData.audio)
                        stream.modelData.audio.volume = value
                }

                StyledText {
                    text: Math.round((stream.modelData.audio?.volume ?? 0) * 100) + "%"
                }
            }

            StyledText {
                anchors.centerIn: parent
                width: list.width - 24
                visible: list.count === 0
                horizontalAlignment: Text.AlignHCenter
                wrapMode: Text.WordWrap
                text: "No apps are playing audio"
                color: Theme.textMuted
            }
        }
    }
}
