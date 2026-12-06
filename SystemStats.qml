pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads all system data ONCE. Bars and readouts use SystemStats.cpu, SystemStats.mem, etc.
// Only data in here, nothing visible.
Singleton
{
    property int cpu: 0
    property int mem: 0
    property real lastTotal: 0
    property real lastIdle: 0

    FileView
    {
        id: memFile
        path: "/proc/meminfo"
        onLoaded:
        {
            const text = memFile.text()
            const total = parseInt(text.match(/MemTotal:\s+(\d+)/)[1])
            const available = parseInt(text.match(/MemAvailable:\s+(\d+)/)[1])
            mem = Math.round((total - available) / total * 100)
        }
    }

    FileView
    {
        id: statFile
        path: "/proc/stat"
        onLoaded:
        {
            const parts = statFile.text().split("\n")[0].trim().split(/\s+/)

            let total = 0
            for (let i = 1; i < parts.length; i++)
            {
                total += parseInt(parts[i])
            }
            const idle = parseInt(parts[4]) + parseInt(parts[5])

            const diffTotal = total - lastTotal
            const diffIdle = idle - lastIdle
            if (lastTotal > 0 && diffTotal > 0)
            {
                cpu = Math.round((1 - diffIdle / diffTotal) * 100)
            }

            lastTotal = total
            lastIdle = idle
        }
    }

    Timer
    {
        interval: 1000
        running: true
        repeat: true
        onTriggered:
        {
            memFile.reload()
            statFile.reload()
        }
    }
}
