import Quickshell
import Quickshell.Io
import QtQuick

// pending updates from cachy-update, checked every 30 minutes and after each upgrade
Scope {
    id: root

    property int count: 0
    readonly property bool upgrading: upgradeProc.running

    function check(): void {
        if (!upgradeProc.running)
            checkProc.running = true;
    }

    function upgrade(): void {
        upgradeProc.running = true;
    }

    Timer {
        interval: 30 * 60 * 1000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: root.check()
    }

    // prints one "name old -> new" line per pending update
    Process {
        id: checkProc
        command: ["cachy-update", "--list"]
        stdout: StdioCollector {
            onStreamFinished: root.count = text.split("\n").filter(l => l.includes("->")).length
        }
    }

    // hypr/modules/rules.lua floats windows with this class
    Process {
        id: upgradeProc
        command: ["ghostty", "--class=dev.update.terminal", "--title=System update", "-e", "sh", "-c", "cachy-update; printf '\\nPress enter to close'; read _"]
        onExited: root.check()
    }
}
