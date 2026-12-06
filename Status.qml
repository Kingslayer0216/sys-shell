import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Row
{
    spacing: Theme.unit * 2

    // Short names for the service values, so the code below stays readable
    property int cpu: SystemStats.cpu
    property int mem: SystemStats.mem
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

    // --- CPU (only when there is no telemetry screen, e.g. on the laptop) ---
    Row
    {
        visible: !Config.hasTelemetryScreen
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

    // --- MEM (only when there is no telemetry screen) ---
    Row
    {
        visible: !Config.hasTelemetryScreen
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

    // --- STATUS (always shown, watches everything) ---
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
}
