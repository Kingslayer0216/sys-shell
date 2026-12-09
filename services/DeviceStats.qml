pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Wireless devices: 2.4 GHz dongles (G535, Aerox 9) and connected Bluetooth devices.
// Battery levels, BT versions and battery history. Only data, nothing visible.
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

            // --- LAPTOP: laptop battery via UPower (untested) ---
    // UPower's "display device" is the battery the system shows (all batteries combined).
    // On a desktop there is none, so this stays null and nothing shows up.
    property var laptopBattery: (UPower.displayDevice?.isLaptopBattery && UPower.displayDevice?.isPresent)
                                ? UPower.displayDevice : null

    // UPower's percentage, as 0–100 (handles both 0–1 and 0–100 to be safe)
    function percentOf(dev)
    {
        const p = dev?.percentage ?? 0
        return Math.round(p <= 1 ? p * 100 : p)
    }

    // --- All connected devices, in one list ---
    property var devices:
    {
        let list = []

        // NEW: laptop battery first, so it's first in the battery island
        if (laptopBattery)
            list.push({ name: "LAPTOP", type: "laptop", battery: percentOf(laptopBattery),
                        charging: laptopBattery.state === UPowerDeviceState.Charging, source: "upower" })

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
        if (/phone/.test(s)) return "phone"
        if (/mouse/.test(s)) return "mouse"
        if (/keyboard/.test(s)) return "keyboard"
        if (/controller|gamepad|gaming|dualsense|xbox/.test(s)) return "controller"
        return "other"
    }

    // --- Headset battery (headsetcontrol is optional) ---
    // Through sh: if headsetcontrol isn't installed, the output is just empty,
    // JSON.parse fails, the catch sets headsetOn = false, and nothing gets logged.
    Process
    {
        id: headsetProc
        command: ["sh", "-c", "command -v headsetcontrol >/dev/null && headsetcontrol -b -o json"]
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

    // --- Mouse battery (rivalcfg is optional, installed with pipx) ---
    // Already through sh, so a missing rivalcfg just gives empty output.
    Process
    {
        id: mouseProc
        command: ["sh", "-c", "~/.local/bin/rivalcfg --battery-level 2>/dev/null"]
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

    // Asks every source for fresh numbers (timer + when a panel opens)
    function refresh()
    {
        headsetProc.running = true
        mouseProc.running = true
        checkBtVersions()
    }

        // --- BT versions: address → "5.4", asked once per device ---
    property var btVersions: ({})

        // Re-check whenever a BT device connects or disconnects,
        // after a short wait so the new connection can settle
    property int btConnectedCount: Bluetooth.devices.values.filter(d => d.connected).length
    onBtConnectedCountChanged: btCheckDelay.restart()

    Timer
    {
        id: btCheckDelay
        interval: 3000
        onTriggered: checkBtVersions()
    }

        // --- BT audio codec (untested: needs BT headphones) ---
        // PipeWire's BT audio nodes, tracked so their properties get filled in
    property var btAudioNodes: Pipewire.nodes.values.filter(n => (n.name ?? "").startsWith("bluez_"))
    PwObjectTracker { objects: btAudioNodes }

    // "54:10:4F:..." → "AAC", or "" if the device has no audio node
    function codecFor(address)
    {
        const key = address.replace(/:/g, "_")
        const node = btAudioNodes.find(n => n.name.includes(key))
        return node?.properties?.["api.bluez5.codec"]?.toUpperCase() ?? ""
    }

    // Asks hcitool for one device's BT version.
    // Through sh with 2>/dev/null, so a missing hcitool gives no warning (just "LE").
    Process
    {
        id: btInfoProc
        property string address: ""
        onExited: checkBtVersions()     // check the next device, if any
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const match = text.match(/LMP Version: ([\d.]+)/)
                // Make a copy, change it, and put it back.
                // No answer from a connected device = most likely BLE
                const copy = Object.assign({}, btVersions)
                copy[btInfoProc.address] = match ? match[1] : "LE"
                btVersions = copy
            }
        }
    }

    // Finds one connected device we haven't asked yet, and asks it
    function checkBtVersions()
    {
        if (btInfoProc.running) return
        for (const d of Bluetooth.devices.values)
        {
            if (d.connected && !(d.address in btVersions))
            {
                btInfoProc.address = d.address
                btInfoProc.command = ["sh", "-c", "hcitool info " + d.address + " 2>/dev/null"]
                btInfoProc.running = true
                return
            }
        }
    }

    // Batteries change slowly: every 30 seconds is plenty
    Timer
    {
        interval: 30000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: refresh()
    }

        // --- Battery history for the drain timer ---
    // name → list of { time, battery }, oldest first
    property var history: ({})

    // Writes down every device's battery right now
    function recordHistory()
    {
        const now = Date.now()                      // milliseconds since 1970
        const copy = Object.assign({}, history)
        for (const d of devices)
        {
            let samples = copy[d.name] ?? []
            const last = samples[samples.length - 1]

            // Charging, or the battery went up: start over
            if (d.charging || (last && d.battery > last.battery)) samples = []

            samples = samples.concat([{ time: now, battery: d.battery }])
            // Keep only the last 3 hours
            samples = samples.filter(s => now - s.time <= 3 * 60 * 60000)
            copy[d.name] = samples
        }
        history = copy
    }

    // Minutes left for a device, or -1 if we can't tell yet
    function timeLeft(name)
    {
        // Laptop: UPower measures the real time left (in seconds), better than our guess
        if (name === "LAPTOP" && laptopBattery)
            return laptopBattery.timeToEmpty > 0 ? Math.round(laptopBattery.timeToEmpty / 60) : -1

        const samples = history[name] ?? []
        if (samples.length < 2) return -1

        const first = samples[0]
        const last = samples[samples.length - 1]
        const minutes = (last.time - first.time) / 60000
        const dropped = first.battery - last.battery

        if (minutes < 10 || dropped < 2) return -1      // not enough data yet

        const perMinute = dropped / minutes
        return Math.round(last.battery / perMinute)
    }

    // Write down the batteries once a minute
    Timer
    {
        interval: 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: recordHistory()
    }
}
