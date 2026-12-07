import QtQuick
import Quickshell
import qs.services
import qs.components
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

        KanjiLabel { text: "処理"; anchors.verticalCenter: parent.verticalCenter }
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
            color: Theme.loadColor(SystemStats.cpu, 70, 90)
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.cpuTemp).padStart(3, "0") + "°C"
            color: Theme.loadColor(SystemStats.cpuTemp, 70, 85)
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

        KanjiLabel { text: "記憶"; anchors.verticalCenter: parent.verticalCenter }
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
            color: Theme.loadColor(SystemStats.mem, 70, 90)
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

        KanjiLabel { text: "映像"; anchors.verticalCenter: parent.verticalCenter }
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
            color: Theme.loadColor(SystemStats.gpuLoad, 70, 90)
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        Text
        {
            text: String(SystemStats.gpuTemp).padStart(3, "0") + "°C"
            color: Theme.loadColor(SystemStats.gpuTemp, 75, 90)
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
            color: Theme.loadColor(SystemStats.vram, 70, 90)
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
