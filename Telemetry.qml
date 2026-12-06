import QtQuick
import Quickshell
import Quickshell.Io

Row
{
    spacing: Theme.unit * 2
    property int cpuTemp: 0
    property int gpuTemp: 0

    Process
    {
        id: sensorsProc
        command: ["sensors", "-j"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const data = JSON.parse(text)
                for (const chip in data)
                {
                    if (chip.startsWith("k10temp"))
                        cpuTemp = Math.round(data[chip]["Tctl"]["temp1_input"])
                    if (chip.startsWith("amdgpu"))
                        gpuTemp = Math.round(data[chip]["edge"]["temp1_input"])
                }
            }
        }
    }

    Timer
    {
        interval: 2000
        running: true
        repeat: true
        onTriggered: sensorsProc.running = true
    }

    // --- CPU temp ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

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
            text: String(cpuTemp).padStart(3, "0") + "°C"
            color: cpuTemp > 85 ? Theme.warn : cpuTemp > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- GPU temp ---
    Row
    {
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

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
            text: String(gpuTemp).padStart(3, "0") + "°C"
            color: gpuTemp > 90 ? Theme.warn : gpuTemp > 75 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
