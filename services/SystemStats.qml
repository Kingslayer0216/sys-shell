pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// System data: CPU, memory, temperatures and GPU (AMD driver files or nvidia-smi).
// Only data, nothing visible.
Singleton
{
    // --- CPU + memory ---
    property int cpu: 0                 // % load, all cores together
    property int mem: 0                 // % RAM used
    property real lastTotal: 0          // CPU counters from the last read
    property real lastIdle: 0

    // --- Temperatures + GPU ---
    property int cpuTemp: 0             // °C
    property int gpuTemp: 0             // °C
    property int gpuLoad: 0             // % busy
    property real vramUsed: 0           // bytes (AMD) or MB (NVIDIA): only used as a ratio
    property real vramTotal: 1          // 1, never 0
    property int vram: Math.round(vramUsed / vramTotal * 100)   // % used

    property string amdGpuDir: ""       // e.g. "/sys/class/drm/card1/device", "" = no AMD GPU
    property bool hasNvidia: false

    // --- Memory ---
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

    // --- CPU load: the difference between two reads of /proc/stat ---
    FileView
    {
        id: statFile
        path: "/proc/stat"
        onLoaded:
        {
            // First line: "cpu  user nice system idle iowait irq softirq ..."
            const parts = statFile.text().split("\n")[0].trim().split(/\s+/)

            let total = 0
            for (let i = 1; i < parts.length; i++)
            {
                total += parseInt(parts[i])
            }
            const idle = parseInt(parts[4]) + parseInt(parts[5])   // idle + iowait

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

    // --- Temperatures (lm_sensors). ?. and ?? keep the old value if a field is missing ---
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
                    // AMD CPU (desktop)
                    if (chip.startsWith("k10temp"))
                        cpuTemp = Math.round(data[chip]["Tctl"]?.["temp1_input"] ?? cpuTemp)

                        // --- LAPTOP: Intel CPU temp ---
                    if (chip.startsWith("coretemp"))
                        cpuTemp = Math.round(data[chip]["Package id 0"]?.["temp1_input"] ?? cpuTemp)

                    // AMD GPU (desktop)
                    if (chip.startsWith("amdgpu"))
                        gpuTemp = Math.round(data[chip]["edge"]?.["temp1_input"] ?? gpuTemp)
                }
            }
        }
    }

    // --- AMD GPU: find its card once (only AMD cards have gpu_busy_percent) ---
    Process
    {
        id: findAmdProc
        command: ["sh", "-c", "ls -d /sys/class/drm/card*/device/gpu_busy_percent 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const file = text.trim()
                amdGpuDir = file ? file.replace("/gpu_busy_percent", "") : ""
            }
        }
    }

    // --- AMD GPU: load and VRAM from the driver's files ---
    FileView { id: gpuBusyFile; path: amdGpuDir ? amdGpuDir + "/gpu_busy_percent" : ""; onLoaded: gpuLoad = parseInt(text()) }
    FileView { id: vramUsedFile; path: amdGpuDir ? amdGpuDir + "/mem_info_vram_used" : ""; onLoaded: vramUsed = parseInt(text()) }
    FileView { id: vramTotalFile; path: amdGpuDir ? amdGpuDir + "/mem_info_vram_total" : ""; onLoaded: vramTotal = parseInt(text()) }

        // --- LAPTOP: NVIDIA GPU via nvidia-smi ---
    // "12, 51, 300, 2048" = load %, temp °C, VRAM used MB, VRAM total MB.
    // Tried once at startup; no NVIDIA GPU = hasNvidia stays false and it never runs again.
    Process
    {
        id: nvidiaProc
        command: ["sh", "-c", "command -v nvidia-smi >/dev/null && nvidia-smi --query-gpu=utilization.gpu,temperature.gpu,memory.used,memory.total --format=csv,noheader,nounits"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const parts = text.trim().split(",").map(s => parseInt(s))
                if (parts.length < 4 || parts.some(isNaN)) return      // no NVIDIA GPU
                hasNvidia = true
                gpuLoad = parts[0]
                gpuTemp = parts[1]
                vramUsed = parts[2]
                vramTotal = parts[3]
            }
        }
    }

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

    // Every 2 s: temperatures + GPU
    Timer
    {
        interval: 2000
        running: true
        repeat: true
        onTriggered:
        {
            sensorsProc.running = true
            if (amdGpuDir)
            {
                gpuBusyFile.reload()
                vramUsedFile.reload()
            }
            if (hasNvidia) nvidiaProc.running = true
        }
    }
}
