import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Io

Row
{
    spacing: Theme.unit * 2
    property int cpu: 0
    property int mem: 0
    property real lastTotal: 0
    property real lastIdle: 0
    property int vol: Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100)
    property string level: (cpu > 90 || mem > 90) ? "WARNING" : (cpu > 70 || mem > 70) ? "CAUTION" : "NOMINAL"
    property color levelColor: level === "WARNING" ? Theme.warn : level === "CAUTION" ? Theme.active : Theme.ok
    property string cause:
    {
        let parts = []
        if (cpu > 70) parts.push("CPU")
        if (mem > 70) parts.push("MEM")
        return parts.join("+")
    }

    PwObjectTracker
    {
        id: pwTracker
        objects: [Pipewire.defaultAudioSink]
    }

    // --- VOL ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "音量"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }
        Text
        {
            text: "VOL"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(vol).padStart(3, "0") + "%"
            color: vol > 90 ? Theme.warn : vol > 60 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- CPU ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "処理"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }
        Text
        {
            text: "CPU"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(cpu).padStart(3, "0") + "%"
            color: cpu > 90 ? Theme.warn : cpu > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- MEM ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "記憶"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }
        Text
        {
            text: "MEM"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(mem).padStart(3, "0") + "%"
            color: mem > 90 ? Theme.warn : mem > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }
        // --- NET ---
        Network
        {
            anchors.verticalCenter: parent.verticalCenter
        }

    // --- STATUS ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "状態"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }
        Rectangle
        {
            width: 6
            height: 6
            color: levelColor
            anchors.verticalCenter: parent.verticalCenter
            SequentialAnimation on opacity
            {
                loops: Animation.Infinite
                NumberAnimation { to: 0.2; duration: level === "WARNING" ? 200 : 600 }
                NumberAnimation { to: 1.0; duration: level === "WARNING" ? 200 : 600 }
            }
        }
        
        Text
        {
            text: level === "NOMINAL" ? "STATUS: NOMINAL" : level + ": " + cause
            color: levelColor
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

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