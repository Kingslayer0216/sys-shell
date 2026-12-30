import QtQuick
import Quickshell
import Quickshell.Services.UPower
import qs.components
import qs.services
import qs

PopupWindow
{
    implicitWidth: 260
    implicitHeight: header.height + content.height + profiles.height + Theme.unit * 8
    color: "transparent"

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Text
    {
        id: header
        text: Labels.title("MONITOR", "monitor")
        color: Theme.active
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.letterSpacing: 2
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: Theme.unit * 2
    }
    Column
    {
        id: content
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Gauge { width: parent.width; label: "CPU"; value: SystemStats.cpu }
        Gauge { width: parent.width; label: "CPU TEMP"; value: SystemStats.cpuTemp; valueText: SystemStats.cpuTemp + "°C"; caution: 70; warning: 85 }
        Gauge { width: parent.width; label: "MEM"; value: SystemStats.mem }
        Gauge { width: parent.width; label: "GPU"; value: SystemStats.gpuLoad }
        Gauge { width: parent.width; label: "GPU TEMP"; value: SystemStats.gpuTemp; valueText: SystemStats.gpuTemp + "°C"; caution: 75; warning: 90 }
        Gauge { width: parent.width; label: "VRAM"; value: SystemStats.vram }
                    // --- LAPTOP: brightness (hidden without a backlight) ---
        Column
        {
            visible: Brightness.hasBacklight
            width: parent.width
            spacing: Theme.unit / 2

            Row
            {
                spacing: Theme.unit
                Text
                {
                    text: "BRIGHT"
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                KanjiLabel { text: Labels.get("brightness"); anchors.verticalCenter: parent.verticalCenter }
                Text
                {
                    text: String(Math.round(Brightness.value * 100)).padStart(3, "0") + "%"
                    color: Theme.info
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
            }

            HudSlider
            {
                width: parent.width
                value: Brightness.value
                color: Theme.active
                onMoved: (v) => Brightness.set(v)
            }
        }
    }

    Row
    {
        id: profiles
        anchors.top: content.bottom
        anchors.left: parent.left
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Repeater
        {
            model: [
                { name: "ECO",  profile: PowerProfile.PowerSaver },
                { name: "BAL",  profile: PowerProfile.Balanced },
                { name: "PERF", profile: PowerProfile.Performance }
            ]

            delegate: CutButton
            {
                required property var modelData
                text: modelData.name
                selected: PowerProfiles.profile === modelData.profile
                onClicked: PowerProfiles.profile = modelData.profile
            }
        }
    }
}
