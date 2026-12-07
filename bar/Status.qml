import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs

Row
{
    id: root
    spacing: Theme.unit * 2

    // Sent when VOL or STATUS is clicked. MainBar decides what opens.
    signal volClicked()
    signal statusClicked()

    // Short names for the service values, so the code below stays readable
    property int cpu: SystemStats.cpu
    property int mem: SystemStats.mem
    property int cpuTemp: SystemStats.cpuTemp
    property int gpuTemp: SystemStats.gpuTemp
    property string link: NetworkStats.quality
    property int vol: Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100)

    // Everything that is critical right now
    property var warnings:
    {
        let w = []
        if (cpu > 90) w.push("CPU")
        if (mem > 90) w.push("MEM")
        if (cpuTemp > 85) w.push("CPU TEMP")
        if (gpuTemp > 90) w.push("GPU TEMP")
        if (link === "BAD" || link === "DOWN") w.push("LINK")
        return w
    }

    // Everything that is getting high right now
    property var cautions:
    {
        let c = []
        if (cpu > 70) c.push("CPU")
        if (mem > 70) c.push("MEM")
        if (cpuTemp > 70) c.push("CPU TEMP")
        if (gpuTemp > 75) c.push("GPU TEMP")
        if (link === "SLOW") c.push("LINK")
        return c
    }

    property string level: warnings.length > 0 ? "WARNING" : cautions.length > 0 ? "CAUTION" : "NOMINAL"
    property color levelColor: level === "WARNING" ? Theme.warn : level === "CAUTION" ? Theme.active : Theme.ok
    property string cause: (level === "WARNING" ? warnings : cautions).join("+")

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
        // Handlers are invisible, so the Row doesn't try to place them
        TapHandler { onTapped: root.volClicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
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
        // Handlers are invisible, so the Row doesn't try to place them
        TapHandler { onTapped: root.statusClicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
}
