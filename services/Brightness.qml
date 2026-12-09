pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// LAPTOP: screen brightness (untested). Reads /sys/class/backlight, sets it with brightnessctl.
// No backlight (desktop) = dir stays empty and the slider hides.
Singleton
{
    property string dir: ""                     // e.g. /sys/class/backlight/intel_backlight
    property bool hasBacklight: dir !== ""
    property real current: 0
    property real maxValue: 1
    property real value: current / maxValue     // 0–1, for the slider

    // The backlight folder's name differs per laptop: find it once
    Process
    {
        command: ["sh", "-c", "ls -d /sys/class/backlight/* 2>/dev/null | head -n 1"]
        running: true
        stdout: StdioCollector { onStreamFinished: dir = text.trim() }
    }

    FileView { id: currentFile; path: dir ? dir + "/brightness" : ""; onLoaded: current = parseInt(text()) || 0 }
    FileView { id: maxFile; path: dir ? dir + "/max_brightness" : ""; onLoaded: maxValue = parseInt(text()) || 1 }

    // --- Setting it ---
    // While brightnessctl is busy, only the LAST value is kept (dragging calls set() a lot)
    property int pending: -1

    Process
    {
        id: setProc
        onExited:
        {
            if (pending >= 0)
            {
                const p = pending
                pending = -1
                run(p)
            }
        }
    }

    function run(percent)
    {
        setProc.command = ["brightnessctl", "set", percent + "%"]
        setProc.running = true
    }

    // v = 0–1 from the slider
    function set(v)
    {
        const percent = Math.max(1, Math.round(v * 100))   // never 0: no black screen
        current = v * maxValue                             // move the slider right away
        if (setProc.running) pending = percent
        else run(percent)
    }

    // The brightness keys change it too
    Timer
    {
        interval: 2000
        running: hasBacklight
        repeat: true
        onTriggered: currentFile.reload()
    }
}