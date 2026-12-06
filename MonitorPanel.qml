import QtQuick
import Quickshell

PopupWindow
{
    implicitWidth: 260
    implicitHeight: header.height + content.height + Theme.unit * 6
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
        id : header
        text: "MONITOR // 監視"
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
    }
}