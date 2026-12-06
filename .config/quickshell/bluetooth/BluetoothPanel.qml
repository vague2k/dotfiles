import Quickshell
import Quickshell.Bluetooth
import QtQuick
import QtQuick.Layouts
import "../common"

PopupPanel {
    id: root

    readonly property var adapter: Bluetooth.defaultAdapter
    // device paired from this panel. it gets trusted and connected once paired.
    property var pairingDevice: null
    // connected first, then paired, then every other device with a name
    readonly property var devices: (adapter?.devices.values ?? []).filter(device => known(device) || device.deviceName).sort((a, b) => rank(a) - rank(b) || a.name.localeCompare(b.name)).map(device => ({
                device: device,
                section: known(device) ? "Known" : "Available"
            }))

    function known(device) {
        return device.connected || device.paired || device.bonded;
    }

    function rank(device) {
        return device.connected ? 0 : known(device) ? 1 : 2;
    }

    // what a left click does: disconnect, connect, cancel pairing or pair
    function primaryAction(device) {
        if (device.connected) {
            device.disconnect();
        } else if (known(device)) {
            device.connect();
        } else if (device.pairing) {
            device.cancelPair();
        } else {
            pairingDevice = device;
            device.pair();
        }
    }

    name: "bluetooth"
    title: "Bluetooth"
    alignRight: true

    // scan while the panel is open and bluetooth is on. bluez refuses to scan
    // ("Resource Not Ready") for a moment after powering on, so keep asking
    // every second until it is.
    Timer {
        interval: 1000
        repeat: true
        triggeredOnStart: true
        running: root.visible && root.adapter?.state === BluetoothAdapterState.Enabled && !root.adapter.discovering
        onTriggered: root.adapter.discovering = true
    }

    onVisibleChanged: if (!visible && adapter?.discovering)
        adapter.discovering = false

    Connections {
        target: root.pairingDevice

        function onPairedChanged() {
            const device = root.pairingDevice;
            if (!device.paired)
                return;
            root.pairingDevice = null;
            device.trusted = true;
            device.connect();
        }
    }

    Card {
        visible: root.adapter !== null

        RowLayout {
            Layout.fillWidth: true
            spacing: Theme.sectionSpacing

            // bluetooth when on, bluetooth-off when off
            Glyph {
                font.pixelSize: Theme.smallIconSize
                text: root.adapter?.enabled ? "\uea37" : "\ueceb"
                color: root.adapter?.enabled ? Theme.accentPrimary : Theme.textMuted
            }

            Heading {
                Layout.fillWidth: true
                text: "Adapter"
            }

            StyledSwitch {
                checked: root.adapter?.enabled ?? false
                onToggled: root.adapter.enabled = !root.adapter.enabled
            }
        }
    }

    Card {
        Layout.fillHeight: true
        visible: root.adapter?.enabled ?? false
        title: "Devices"

        ListView {
            id: list
            Layout.fillWidth: true
            Layout.fillHeight: true
            clip: true
            spacing: Theme.spacing
            model: root.devices

            section.property: "section"
            section.delegate: StyledText {
                required property string section

                width: list.width
                height: 24
                verticalAlignment: Text.AlignVCenter
                text: section
                color: Theme.textSecondary
            }

            delegate: ListRow {
                id: row
                required property var modelData
                readonly property var device: modelData.device

                width: list.width
                clickable: true
                onClicked: button => {
                    if (button === Qt.RightButton) {
                        menu.device = row.device;
                        menu.popup();
                    } else {
                        root.primaryAction(row.device);
                    }
                }

                // bluetooth-connected when connected, else bluetooth
                Glyph {
                    font.pixelSize: Theme.smallIconSize
                    text: row.device.connected ? "\uecea" : "\uea37"
                    color: row.device.connected ? Theme.accentPrimary : Theme.textMuted
                }

                StyledText {
                    Layout.fillWidth: true
                    text: row.device.name
                    elide: Text.ElideRight
                }

                StyledText {
                    visible: row.device.pairing
                    text: "Pairing..."
                    color: Theme.textMuted
                }
            }

            StyledText {
                anchors.centerIn: parent
                visible: list.count === 0
                text: root.adapter?.discovering ? "Looking for devices..." : "No devices found"
                color: Theme.textMuted
            }
        }
    }

    // right click menu for a device row
    ContextMenu {
        id: menu

        property var device: null

        ContextMenuItem {
            visible: menu.device?.connected ?? false
            text: "Disconnect"
            onTriggered: menu.device.disconnect()
        }

        ContextMenuItem {
            visible: (menu.device?.paired ?? false) && !menu.device.connected
            text: "Connect"
            onTriggered: menu.device.connect()
        }

        ContextMenuItem {
            visible: menu.device ? !root.known(menu.device) : false
            text: menu.device?.pairing ? "Cancel pairing" : "Pair"
            onTriggered: root.primaryAction(menu.device)
        }

        // trusted devices can reconnect on their own, like a controller's PS button
        ContextMenuItem {
            visible: menu.device?.paired ?? false
            text: menu.device?.trusted ? "Untrust" : "Trust"
            onTriggered: menu.device.trusted = !menu.device.trusted
        }

        ContextMenuItem {
            visible: menu.device?.paired ?? false
            text: "Forget"
            textColor: Theme.accentRed
            onTriggered: menu.device.forget()
        }
    }

    StyledText {
        visible: !root.adapter
        text: "No Bluetooth adapter found"
        color: Theme.textMuted
    }

    // keeps the cards at the top when the device list is hidden
    Item {
        Layout.fillHeight: true
        visible: !(root.adapter?.enabled ?? false)
    }
}
