import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import Quickshell.Io
Row
{
    spacing: Theme.unit * 2
    property int cpu: 0
    property int mem: 0

    PwObjectTracker
    {
        id: pwTracker
        objects: [Pipewire.defaultAudioSink]
    }
    Text
    {
        text: "VOL " + String(Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100)).padStart(3, "0") + "%"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    Text
    {
    text: "CPU " + String(cpu).padStart(3, "0") + "%"
    color: Theme.dim
    font.family: Theme.font
    font.pixelSize: Theme.fontSize
    }
    Text
    {
        text: "MEM " + String(mem).padStart(3, "0") + "%"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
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
    Timer
    {
        interval: 1000
        running: true
        repeat: true
        onTriggered:
        {
            memFile.reload()
        }
    }
}