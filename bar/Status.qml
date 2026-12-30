import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.services
import qs.components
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
    
    // --- Capture: camera button, or REC + time while recording (click to stop) ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        KanjiLabel { text: "撮影"; anchors.verticalCenter: parent.verticalCenter }
        Text
        {
            text: Capture.recording ? "● REC " + Capture.recordTime() : "\uf030"     // \uf030 = camera icon
            color: Capture.recording ? Theme.warn : captureHover.hovered ? Theme.active : Theme.text
            font.family: Capture.recording ? Theme.font : Theme.fontIcon
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter

            SequentialAnimation on opacity       // REC blinks
            {
                running: Capture.recording
                loops: Animation.Infinite
                NumberAnimation { to: 0.3; duration: 600 }
                NumberAnimation { to: 1.0; duration: 600 }
            }
        }

        TapHandler
        {
            onTapped:
            {
                if (Capture.recording) Capture.stop()
                else Capture.barOpen = !Capture.barOpen
            }
        }
        HoverHandler { id: captureHover; cursorShape: Qt.PointingHandCursor }
    }

    // --- VOL ---
    Readout
    {
        kanji: "音量"; label: "VOL"
        value: String(vol).padStart(3, "0") + "%"
        valueColor: vol > 90 ? Theme.warn : vol > 60 ? Theme.active : Theme.text
        anchors.verticalCenter: parent.verticalCenter

        TapHandler { onTapped: root.volClicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    // --- CPU + MEM (only without a telemetry screen, e.g. on the laptop) ---
    Readout
    {
        visible: !Config.hasTelemetryScreen
        kanji: "処理"; label: "CPU"
        value: String(cpu).padStart(3, "0") + "%"
        valueColor: Theme.loadColor(cpu, 70, 90)
        anchors.verticalCenter: parent.verticalCenter
    }
    Readout
    {
        visible: !Config.hasTelemetryScreen
        kanji: "記憶"; label: "MEM"
        value: String(mem).padStart(3, "0") + "%"
        valueColor: Theme.loadColor(mem, 70, 90)
        anchors.verticalCenter: parent.verticalCenter
    }

    // --- STATUS (always shown, watches everything) ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        KanjiLabel { text: "状態"; anchors.verticalCenter: parent.verticalCenter }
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
        TapHandler { onTapped: root.statusClicked() }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }
}
