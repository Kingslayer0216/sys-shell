pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Reads all system data ONCE. Bars and readouts use SystemStats.cpu, SystemStats.gpuTemp, etc.
// Only data in here, nothing visible.
Singleton
{
    // --- CPU + memory ---
    property int cpu: 0
    property int mem: 0
    property real lastTotal: 0
    property real lastIdle: 0

    // --- Temperatures + GPU ---
    property int cpuTemp: 0
    property int gpuTemp: 0
    property int gpuLoad: 0
    property real vramUsed: 0
    property real vramTotal: 1
    property int vram: Math.round(vramUsed / vramTotal * 100)   // % used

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
                        cpuTemp = Math.round(data[chip]["Tctl"]?.["temp1_input"] ?? cpuTemp)
                        // --- LAPTOP: Intel CPU temp (untested) ---
                    if (chip.startsWith("coretemp"))
                        cpuTemp = Math.round(data[chip]["Package id 0"]?.["temp1_input"] ?? cpuTemp)
                    if (chip.startsWith("amdgpu"))
                        gpuTemp = Math.round(data[chip]["edge"]?.["temp1_input"] ?? gpuTemp)
                }
            }
        }
    }

    FileView { id: gpuBusyFile; path: "/sys/class/drm/card1/device/gpu_busy_percent"; onLoaded: gpuLoad = parseInt(text()) }
    FileView { id: vramUsedFile; path: "/sys/class/drm/card1/device/mem_info_vram_used"; onLoaded: vramUsed = parseInt(text()) }
    FileView { id: vramTotalFile; path: "/sys/class/drm/card1/device/mem_info_vram_total"; onLoaded: vramTotal = parseInt(text()) }

    // Every second: CPU + memory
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

    // Every 2 seconds: temperatures + GPU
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
}
