pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth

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

    // --- All connected devices, in one list ---
    property var devices:
    {
        let list = []

        if (headsetOn)
            list.push({ name: "G535", type: "headset", battery: headsetBattery,
                        charging: headsetCharging, source: "headsetcontrol" })

        if (mouseOn)
            list.push({ name: "AEROX 9", type: "mouse", battery: mouseBattery,
                        charging: mouseCharging, source: "rivalcfg" })
        for (const d of Bluetooth.devices.values)
        {
            if (!d.connected || !d.batteryAvailable) continue
            list.push({ name: d.name, type: typeFor(d.name, d.icon), battery: Math.round(d.battery * 100),
            charging: false, source: "bluetooth" })
        }

        return list
    }
    // Guesses a device type from its name (and Bluetooth icon name)
    function typeFor(name, icon)
    {
        const s = (name + " " + (icon ?? "")).toLowerCase()
        if (/buds|earbud|headset|headphone|audio/.test(s)) return "headset"
        if (/mouse/.test(s)) return "mouse"
        if (/keyboard/.test(s)) return "keyboard"
        if (/controller|gamepad|gaming|dualsense|xbox/.test(s)) return "controller"
        return "other"
    }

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