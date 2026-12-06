import Quickshell
import Quickshell.Io
import QtQuick

// cpu, ram, disk and gpu usage, refreshed every 3 seconds
Scope {
    id: root

    property string cpu: "--"
    property string ram: "--"
    property string disk: "--"
    property string gpu: "--"
    property real cpuUsage: 0
    property real ramUsage: 0
    property real diskUsage: 0
    property real gpuUsage: 0

    // cpu usage is the change in /proc/stat since the last read
    property real lastTotal: 0
    property real lastIdle: 0

    Timer {
        interval: 3000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: {
            statsProc.running = true;
            gpuProc.running = true;
        }
    }

    Process {
        id: statsProc
        command: ["sh", "-c", "cat /proc/stat /proc/meminfo; df -P /"]
        stdout: StdioCollector {
            onStreamFinished: {
                const lines = text.split("\n");
                const line = prefix => lines.find(l => l.startsWith(prefix)) ?? "";
                const kib = prefix => Number(line(prefix).match(/\d+/)?.[0] ?? 0);

                const times = line("cpu ").trim().split(/\s+/).slice(1).map(Number);
                const total = times.reduce((a, b) => a + b, 0);
                const idle = times[3] + times[4];
                if (root.lastTotal && total > root.lastTotal) {
                    root.cpuUsage = 1 - (idle - root.lastIdle) / (total - root.lastTotal);
                    root.cpu = Math.round(root.cpuUsage * 100) + "%";
                }
                root.lastTotal = total;
                root.lastIdle = idle;

                const memTotal = kib("MemTotal:");
                const used = memTotal - kib("MemAvailable:");
                if (memTotal) {
                    root.ramUsage = used / memTotal;
                    root.ram = (used / 1048576).toFixed(1) + " GB";
                }

                // df: filesystem, size, used, available, use%, mount
                const percent = lines.find(l => l.endsWith(" /"))?.split(/\s+/)[4];
                if (percent) {
                    root.disk = percent;
                    root.diskUsage = parseInt(percent) / 100;
                }
            }
        }
    }

    Process {
        id: gpuProc
        command: ["nvidia-smi", "--query-gpu=utilization.gpu", "--format=csv,noheader,nounits"]
        stdout: StdioCollector {
            onStreamFinished: {
                const value = parseInt(text);
                if (!isNaN(value)) {
                    root.gpuUsage = value / 100;
                    root.gpu = value + "%";
                }
            }
        }
    }
}
