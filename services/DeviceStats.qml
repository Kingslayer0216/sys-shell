pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Bluetooth
import Quickshell.Services.Pipewire
import Quickshell.Services.UPower

// Device batteries (laptop, 2.4 GHz dongles, Bluetooth), BT versions and battery history.
// Only data, nothing visible.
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

    // --- Terra Pro mouse (Compx dongle) ---
    property bool terraOn: false
    property int terraBattery: 0
    property bool terraCharging: false
    property int terraMisses: 0     // asleep mouse = no answer, so hide only after 2 misses in a row

    // --- Kernel batteries: controllers etc. from /sys/class/power_supply ---
    // [{ id, name, battery, charging, mac }]
    property var kernelBatteries: []

            // --- LAPTOP: laptop battery via UPower (untested) ---
    // null on desktops, so nothing shows up
    property var laptopBattery: (UPower.displayDevice?.isLaptopBattery && UPower.displayDevice?.isPresent)
                                ? UPower.displayDevice : null

    // UPower percentage as 0–100 (handles both 0–1 and 0–100)
    function percentOf(dev)
    {
        const p = dev?.percentage ?? 0
        return Math.round(p <= 1 ? p * 100 : p)
    }

    // --- All connected devices, in one list ---
    property var devices:
    {
        let list = []

        // Laptop first in the battery island
        if (laptopBattery)
            list.push({ name: "LAPTOP", type: "laptop", battery: percentOf(laptopBattery),
                        charging: laptopBattery.state === UPowerDeviceState.Charging, source: "upower" })

        if (headsetOn)
            list.push({ name: "G535", type: "headset", battery: headsetBattery,
                        charging: headsetCharging, source: "headsetcontrol" })

        if (mouseOn)
            list.push({ name: "AEROX 9", type: "mouse", battery: mouseBattery,
                        charging: mouseCharging, source: "rivalcfg" })

        if (terraOn)
            list.push({ name: "TERRA PRO", type: "mouse", battery: terraBattery,
                        charging: terraCharging, source: "compx" })

        let btWithBattery = []
        for (const d of Bluetooth.devices.values)
        {
            if (!d.connected || !d.batteryAvailable) continue
            btWithBattery.push(d.address.toLowerCase())
            list.push({ name: d.name, type: typeFor(d.name, d.icon), battery: Math.round(d.battery * 100),
            charging: false, source: "bluetooth" })
        }

        // Skip kernel entries that BlueZ already showed (same MAC)
        for (const k of kernelBatteries)
        {
            if (k.mac && btWithBattery.includes(k.mac)) continue
            list.push({ name: k.name, type: typeFor(k.id + " " + k.name, ""), battery: k.battery,
                        charging: k.charging, source: "kernel" })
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

    // --- Headset battery (headsetcontrol, optional: if missing, empty output and no warning) ---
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

    // --- Mouse battery (rivalcfg via pipx, optional) ---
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

    // --- Terra Pro battery (scripts/compx-battery.py, prints one JSON line or nothing) ---
    Process
    {
        id: terraProc
        command: ["python3", Quickshell.shellDir + "/scripts/compx-battery.py"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                try
                {
                    const d = JSON.parse(text)
                    terraOn = true
                    terraBattery = d.percent
                    terraCharging = d.charging
                    terraMisses = 0
                }
                catch (e)
                {
                    // No answer: asleep, off or no dongle
                    terraMisses++
                    if (terraMisses >= 2) terraOn = false
                }
            }
        }
    }

    // --- Kernel batteries (controllers, pens, standard HID dongles) ---
    // scope "Device" = a peripheral, not the laptop's own battery
    // One line per battery: sysfs name|model|capacity|status
    Process
    {
        id: kernelProc
        command: ["sh", "-c",
            "for d in /sys/class/power_supply/*; do " +
            "[ \"$(cat $d/scope 2>/dev/null)\" = Device ] || continue; " +
            "printf '%s|%s|%s|%s\\n' \"${d##*/}\" \"$(cat $d/model_name 2>/dev/null)\" " +
            "\"$(cat $d/capacity 2>/dev/null)\" \"$(cat $d/status 2>/dev/null)\"; done"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                let list = []
                for (const line of text.trim().split("\n"))
                {
                    const [id, model, capacity, status] = line.split("|")
                    if (!id || capacity === "") continue
                    const mac = (id.match(/([0-9a-f]{2}[:_]){5}[0-9a-f]{2}/i)?.[0] ?? "")
                                .replace(/_/g, ":").toLowerCase()
                    list.push({ id: id, name: nameFor(id, model), battery: parseInt(capacity),
                                charging: status === "Charging", mac: mac })
                }
                kernelBatteries = list
            }
        }
    }

    // Nice names for kernel batteries ("ps-controller-battery-44:46:..." → "DUALSENSE")
    function nameFor(id, model)
    {
        if (id.startsWith("ps-controller")) return "DUALSENSE"
        if (id.startsWith("xpadneo") || id.startsWith("xbox")) return "XBOX PAD"
        if (id.startsWith("nintendo")) return "SWITCH PAD"
        if (model) return model.toUpperCase()
        return id.replace(/[-_]battery.*$/, "").toUpperCase()
    }

    // Fresh numbers from every source (timer + when a panel opens)
    function refresh()
    {
        headsetProc.running = true
        mouseProc.running = true
        terraProc.running = true
        kernelProc.running = true
        checkBtVersions()
    }

        // --- BT versions: address → "5.4", asked once per device ---
    property var btVersions: ({})

        // Re-check 3 s after a BT device connects (the link needs a moment to settle)
    property int btConnectedCount: Bluetooth.devices.values.filter(d => d.connected).length
    onBtConnectedCountChanged: btCheckDelay.restart()

    Timer
    {
        id: btCheckDelay
        interval: 3000
        onTriggered: checkBtVersions()
    }

        // --- BT audio codec (untested: needs BT headphones) ---
        // Tracked, so PipeWire fills in their properties
    property var btAudioNodes: Pipewire.nodes.values.filter(n => (n.name ?? "").startsWith("bluez_"))
    PwObjectTracker { objects: btAudioNodes }

    // "54:10:4F:..." → "AAC", or "" if the device has no audio node
    function codecFor(address)
    {
        const key = address.replace(/:/g, "_")
        const node = btAudioNodes.find(n => n.name.includes(key))
        return node?.properties?.["api.bluez5.codec"]?.toUpperCase() ?? ""
    }

    // hcitool asks one device for its BT version (2>/dev/null: no warning if missing)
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
                // No answer from a connected device = most likely BLE
                const copy = Object.assign({}, btVersions)
                copy[btInfoProc.address] = match ? match[1] : "LE"
                btVersions = copy
                saveCache()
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

    // Every 10 min: batteries change slowly, and asking wakes the mouse and headset
    Timer
    {
        interval: 10 * 60000
        running: true
        repeat: true
        triggeredOnStart: true
        onTriggered: refresh()
    }

    // Kernel batteries every minute: just reading files, wakes nothing
    Timer
    {
        interval: 60000
        running: true
        repeat: true
        onTriggered:
        {
            kernelProc.running = true

            // A minute tick that took much longer than a minute = the PC was asleep
            const now = Date.now()
            if (now - lastTick > 3 * 60000) setDongleClock()
            lastTick = now
        }
    }

        // --- Terra Pro dongle clock (scripts/compx-clock.py) ---
    // The dongle forgets the time when it loses power, so: at start, every hour, after suspend
    property double lastTick: Date.now()

    Process
    {
        id: clockProc
        command: ["python3", Quickshell.shellDir + "/scripts/compx-clock.py"]
        running: true
    }

    function setDongleClock()
    {
        clockProc.running = true
    }

    Timer
    {
        interval: 60 * 60000
        running: true
        repeat: true
        onTriggered: setDongleClock()
    }

        // --- Battery history for the drain timer: name → [{ time, battery }], oldest first ---
    property var history: ({})

    // Write down every device's battery
    function recordHistory()
    {
        if (!cacheReady) return
        const now = Date.now()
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
        saveCache()
    }

    // Minutes left for a device, or -1 if we can't tell yet
    function timeLeft(name)
    {
        // Laptop: UPower's estimate if it has one, else our own history
        if (name === "LAPTOP" && laptopBattery?.timeToEmpty > 0)
            return Math.round(laptopBattery.timeToEmpty / 60)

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

    // Once a minute, starting when the cache is loaded
    Timer
    {
        interval: 60000
        running: cacheReady
        repeat: true
        triggeredOnStart: true
        onTriggered: recordHistory()
    }

        // --- Cache: history and BT versions survive a restart ---
    // ~/.cache/quickshell/by-shell/<id>/devices.json
    property bool cacheReady: false

    Process
    {
        command: ["mkdir", "-p", Quickshell.cacheDir]
        running: true
    }

    FileView
    {
        id: cacheFile
        path: Quickshell.cachePath("devices.json")
        printErrors: false      // no file on the first start, that's fine

        onLoaded:
        {
            try
            {
                const saved = JSON.parse(text())
                const now = Date.now()

                // Drop samples older than 3 h (devices that were gone a while)
                let copy = {}
                for (const name in saved.history ?? {})
                {
                    const samples = saved.history[name].filter(s => now - s.time <= 3 * 60 * 60000)
                    if (samples.length > 0) copy[name] = samples
                }
                history = copy

                // Versions found this session win over the saved ones
                btVersions = Object.assign(saved.btVersions ?? {}, btVersions)
            }
            catch (e) {}
            cacheReady = true
        }
        onLoadFailed: cacheReady = true
    }

    function saveCache()
    {
        if (!cacheReady) return

        // "LE" can be a failed check, so those get asked again next start
        let versions = {}
        for (const address in btVersions)
            if (btVersions[address] !== "LE") versions[address] = btVersions[address]

        cacheFile.setText(JSON.stringify({ history: history, btVersions: versions }))
    }
}
