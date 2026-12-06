import QtQuick
import Quickshell
import Quickshell.Io

Row
{
    spacing: Theme.unit * 2
    property int cpuTemp: 0
    property int gpuTemp: 0
    property int gpuLoad: 0
    property real vramUsed: 0
    property real vramTotal: 1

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

    FileView { id: gpuBusyFile; path: "/sys/class/drm/card1/device/gpu_busy_percent"; onLoaded: gpuLoad = parseInt(text()) }
    FileView { id: vramUsedFile; path: "/sys/class/drm/card1/device/mem_info_vram_used"; onLoaded: vramUsed = parseInt(text()) }
    FileView { id: vramTotalFile; path: "/sys/class/drm/card1/device/mem_info_vram_total"; onLoaded: vramTotal = parseInt(text()) }

    Timer
    {
        interval: 2000
        running: true
        repeat: true
        onTriggered:
        {
            sensorsProc.running = true
            gpuBusyFile.reload()
            vramUsedFile.reload()
        }
    }

    // --- CPU load (from SystemStats) ---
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
            text: String(cpuTemp).padStart(3, "0") + "°C"
            color: cpuTemp > 85 ? Theme.warn : cpuTemp > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
    }

    // --- MEM (from SystemStats) ---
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

    // --- GPU: temp, load, VRAM ---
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
            text: String(gpuLoad).padStart(3, "0") + "%"
            color: gpuLoad > 90 ? Theme.warn : gpuLoad > 70 ? Theme.active : Theme.text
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
            property int vramPct: Math.round(vramUsed / vramTotal * 100)
            text: String(vramPct).padStart(3, "0") + "%"
            color: vramPct > 90 ? Theme.warn : vramPct > 70 ? Theme.active : Theme.text
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }
        // --- Network ---
        Network
        {
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
