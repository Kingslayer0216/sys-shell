pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Battery levels of wireless devices (2.4 GHz dongles). Only data, nothing visible.
Singleton
{
    // --- G535 headset ---
    property bool headsetOn: false
    property int headsetBattery: 0
    property bool headsetCharging: false

    // --- Aerox 9 mouse ---
    property bool mouseOn: false
    property int mouseBattery: 0
    property bool mouseCharging: false

    Process
    {
        id: headsetProc
        command: ["headsetcontrol", "-b", "-o", "json"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                try
                {
                    const dev = JSON.parse(text).devices?.[0]
                    const bat = dev?.battery
                    headsetOn = bat?.status === "BATTERY_AVAILABLE" || bat?.status === "BATTERY_CHARGING"
                    headsetBattery = bat?.level ?? 0
                    headsetCharging = bat?.status === "BATTERY_CHARGING"
                }
                catch (e)
                {
                    headsetOn = false
                }
            }
        }
    }

    Process
    {
        id: mouseProc
        command: ["sh", "-c", "~/.local/bin/rivalcfg --battery-level"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const match = text.match(/(\d+)\s*%/)
                mouseOn = match !== null
                mouseBattery = match ? parseInt(match[1]) : 0
                mouseCharging = text.startsWith("Charging")
            }
        }
    }
    function refresh()
    {
    headsetProc.running = true
    mouseProc.running = true
    }

    // Batteries change slowly: every 30 seconds is plenty
    Timer
    {
        interval: 30000
        running: true
        repeat: true
        onTriggered:
        {
            headsetProc.running = true
            mouseProc.running = true
        }
    }
}