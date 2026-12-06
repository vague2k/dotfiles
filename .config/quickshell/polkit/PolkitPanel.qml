import Quickshell
import Quickshell.Hyprland
import Quickshell.Services.Polkit
import Quickshell.Wayland
import Quickshell.Widgets
import QtQuick
import QtQuick.Layouts
import "../common"

// polkit authentication dialog, on the focused monitor
Scope {
    id: root

    readonly property var flow: agent.flow
    readonly property bool active: flow !== null && !flow.isCompleted
    readonly property bool needsInput: active && flow.isResponseRequired
    readonly property string icon: flow?.iconName && Quickshell.hasThemeIcon(flow.iconName) ? Quickshell.iconPath(flow.iconName, true) : ""
    // PAM output, "Checking...", or the failure message
    readonly property string status: {
        if (!active || flow.isCancelled)
            return "";
        if (flow.supplementaryIsError)
            return flow.supplementaryMessage;
        if (!flow.isResponseRequired)
            return "Checking...";
        if (flow.failed)
            return "Authentication failed. Try again.";
        return flow.supplementaryMessage;
    }
    readonly property bool statusIsError: active && !flow.isCancelled && (flow.supplementaryIsError || (flow.failed && flow.isResponseRequired))

    function identityName(identity) {
        return identity ? identity.displayName || identity.string : "";
    }

    function focusPassword() {
        Qt.callLater(() => password.forceActiveFocus());
    }

    function submit() {
        if (!needsInput)
            return;
        flow.submit(password.text);
        password.text = "";
        focusPassword();
    }

    function cancel() {
        if (active)
            flow.cancelAuthenticationRequest();
    }

    PolkitAgent {
        id: agent
    }

    Connections {
        target: root.flow

        function onIsResponseRequiredChanged() {
            if (root.flow?.isResponseRequired)
                root.focusPassword();
        }
    }

    PanelWindow {
        id: panel

        visible: root.active
        screen: Quickshell.screens.find(screen => screen.name === Hyprland.focusedMonitor?.name) ?? null
        focusable: true
        color: "transparent"
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.OnDemand
        WlrLayershell.namespace: "quickshell-polkit"
        onVisibleChanged: if (visible)
            root.focusPassword()

        anchors {
            top: true
            bottom: true
            left: true
            right: true
        }

        HyprlandFocusGrab {
            windows: [panel]
            active: panel.visible
            onCleared: root.cancel()
        }

        Shortcut {
            sequence: "Escape"
            enabled: root.active
            onActivated: root.cancel()
        }

        // swallow clicks outside the dialog so they don't reach windows below
        MouseArea {
            anchors.fill: parent
        }

        Rectangle {
            anchors.centerIn: parent
            width: 440
            implicitHeight: content.implicitHeight + Theme.panelPadding * 2
            color: Theme.bgBase
            border.width: 1
            border.color: root.flow?.supplementaryIsError ? Theme.accentRed : Theme.bgBorder

            ColumnLayout {
                id: content
                anchors.fill: parent
                anchors.margins: Theme.panelPadding
                spacing: Theme.sectionSpacing

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.sectionSpacing

                    Item {
                        Layout.preferredWidth: 32
                        Layout.preferredHeight: 32
                        Layout.alignment: Qt.AlignTop

                        IconImage {
                            anchors.fill: parent
                            visible: root.icon !== ""
                            source: root.icon
                        }

                        StyledText {
                            anchors.centerIn: parent
                            visible: root.icon === ""
                            text: "󰌾"
                            color: Theme.accentPrimary
                            font.pixelSize: 26
                        }
                    }

                    ColumnLayout {
                        Layout.fillWidth: true
                        spacing: 4

                        Heading {
                            Layout.fillWidth: true
                            text: "Authentication required"
                        }

                        StyledText {
                            Layout.fillWidth: true
                            text: root.flow?.message ?? ""
                            color: Theme.textSecondary
                            wrapMode: Text.Wrap
                        }

                        StyledText {
                            Layout.fillWidth: true
                            visible: root.flow?.identities.length === 1 && root.flow.selectedIdentity !== null
                            text: "Authenticating as " + root.identityName(root.flow?.selectedIdentity)
                            color: Theme.textMuted
                            elide: Text.ElideRight
                        }
                    }
                }

                // identity picker, only when there is a choice
                RowLayout {
                    Layout.fillWidth: true
                    visible: (root.flow?.identities.length ?? 0) > 1
                    spacing: 4

                    Repeater {
                        model: parent.visible ? root.flow.identities : []

                        StyledButton {
                            required property var modelData

                            Layout.fillWidth: true
                            ghost: true
                            text: root.identityName(modelData)
                            checked: root.flow?.selectedIdentity === modelData
                            onClicked: root.flow.selectedIdentity = modelData
                        }
                    }
                }

                StyledText {
                    Layout.fillWidth: true
                    visible: text !== ""
                    text: root.status
                    color: root.statusIsError ? Theme.accentRed : Theme.textSecondary
                    wrapMode: Text.Wrap
                }

                RowLayout {
                    Layout.fillWidth: true
                    visible: root.needsInput
                    spacing: Theme.sectionSpacing

                    StyledText {
                        visible: text !== ""
                        text: root.flow?.inputPrompt ?? ""
                        color: Theme.textSecondary
                    }

                    StyledTextField {
                        id: password
                        Layout.fillWidth: true
                        echoMode: root.flow?.responseVisible ? TextInput.Normal : TextInput.Password
                        passwordCharacter: "*"
                        onAccepted: root.submit()
                    }
                }

                RowLayout {
                    Layout.fillWidth: true
                    spacing: Theme.sectionSpacing

                    Item {
                        Layout.fillWidth: true
                    }

                    StyledButton {
                        ghost: true
                        text: "Cancel"
                        onClicked: root.cancel()
                    }

                    StyledButton {
                        enabled: root.needsInput
                        text: "Authenticate"
                        onClicked: root.submit()
                    }
                }
            }
        }
    }
}
