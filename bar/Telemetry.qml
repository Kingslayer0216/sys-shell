import QtQuick
import Quickshell
import qs.services
import qs

// Only the display. All data comes from SystemStats and NetworkStats.
Row
{
    spacing: Theme.unit * 2

    // --- CPU: load + temp ---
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
            text: String(SystemStats.cpu).padStart(3, "0") + "%"
            color: SystemStats.cpu > 90 ? Theme.warn : SystemStats.cpu > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.cpuTemp).padStart(3, "0") + "°C"
            color: SystemStats.cpuTemp > 85 ? Theme.warn : SystemStats.cpuTemp > 70 ? Theme.active : Theme.text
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
            text: String(SystemStats.mem).padStart(3, "0") + "%"
            color: SystemStats.mem > 90 ? Theme.warn : SystemStats.mem > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- GPU: load + temp ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "映像"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }
        Text
        {
            text: "GPU"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.gpuLoad).padStart(3, "0") + "%"
            color: SystemStats.gpuLoad > 90 ? Theme.warn : SystemStats.gpuLoad > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.gpuTemp).padStart(3, "0") + "°C"
            color: SystemStats.gpuTemp > 90 ? Theme.warn : SystemStats.gpuTemp > 75 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- VRAM ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "VRAM"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.vram).padStart(3, "0") + "%"
            color: SystemStats.vram > 90 ? Theme.warn : SystemStats.vram > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- Network ---
    Network
    {
        anchors.verticalCenter: parent.verticalCenter
    }
}
