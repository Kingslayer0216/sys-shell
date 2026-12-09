pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Wifi networks around you: radio, scanning, connecting, bands and locks.
// (The connection you already have lives in NetworkStats.qml.) Only data, nothing visible.
Singleton
{
    // --- Radio on/off ---
    property bool enabled: false        // is the wifi radio on?

    // --- Networks around you, connected first, then by signal ---
    // { ssid, signal 0–100, band, bands ["2.4G", "5G"], secure, inUse }
    property var networks: []

    // --- Saved networks (connect without a password) ---
    property var saved: []

    // --- Band lock per saved network: "" = auto, "bg" = 2.4 GHz, "a" = 5 GHz ---
    property var bandLocks: ({})

    // --- Connecting ---
    property string connecting: ""      // network being worked on, "" = none
    property string failed: ""          // the last network that failed

    // Only on machines with a wifi card
    readonly property bool available: NetworkStats.hasWifi

    // Current wifi network, "" on cable / offline
    readonly property string current: (NetworkStats.online && NetworkStats.netName !== "ETH") ? NetworkStats.netName : ""

    // Band you're on right now (only from a real connection)
    readonly property string currentBand: networks.find(n => isOn(n))?.band ?? ""

    // --- Small helpers ---
    function code(band) { return band === "2.4G" ? "bg" : "a" }       // NetworkManager's names
    function isLocked(ssid) { return (bandLocks[ssid] ?? "") !== "" }

    // Really connected (nmcli already marks a network "in use" while still trying)
    function isOn(net) { return net.inUse && net.ssid === current }

        // --- Radio state: nmcli prints "enabled" or "disabled" ---
    Process
    {
        id: stateProc
        command: ["nmcli", "radio", "wifi"]
        running: true                   // read once at startup
        stdout: StdioCollector
        {
            onStreamFinished: enabled = text.trim() === "enabled"
        }
    }

        // --- Radio on/off, then read the real state back ---
    Process
    {
        id: setProc
        onExited: stateProc.running = true
    }

    function setEnabled(on)
    {
        setProc.command = ["nmcli", "radio", "wifi", on ? "on" : "off"]
        setProc.running = true
    }

        // --- Scanning: the list of networks ---
    Process
    {
        id: scanProc
        // -e no: no escaping. SSID last, so a ":" in a name can't break the split
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,SIGNAL,FREQ,SECURITY,SSID", "device", "wifi", "list"]

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                // One entry per name, collecting all its bands (2.4 + 5 GHz, mesh units)
                const byName = {}
                for (const line of text.trim().split("\n"))
                {
                    const parts = line.split(":")
                    if (parts.length < 5) continue
                    const [inUseMark, signalText, freq, security] = parts
                    const ssid = parts.slice(4).join(":")       // put back any ":" from the name
                    if (!ssid) continue                         // hidden networks have no name

                    const mhz = parseInt(freq)                  // "5180 MHz" → 5180
                    const band = mhz >= 5925 ? "6G" : mhz >= 5000 ? "5G" : "2.4G"
                    const signal = parseInt(signalText) || 0
                    const inUse = inUseMark === "*"

                    let entry = byName[ssid]
                    if (!entry)
                    {
                        entry = { ssid: ssid, signal: 0, band: band, bands: [], secure: false, inUse: false }
                        byName[ssid] = entry
                    }
                    if (!entry.bands.includes(band)) entry.bands.push(band)
                    entry.secure = entry.secure || (security !== "" && security !== "--")

                    // Show the band you're on, otherwise the strongest
                    if (inUse) { entry.inUse = true; entry.band = band; entry.signal = signal }
                    else if (!entry.inUse && signal > entry.signal) { entry.signal = signal; entry.band = band }
                }

                const list = Object.values(byName)
                for (const e of list) e.bands.sort()            // "2.4G", "5G", "6G"
                networks = list.sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal))
            }
        }
    }

    function scan()
    {
        if (available && enabled && !scanProc.running) scanProc.running = true
    }

        // --- Saved networks: "NAME:802-11-wireless" lines from nmcli ---
    Process
    {
        id: savedProc
        command: ["nmcli", "-t", "-e", "no", "-f", "NAME,TYPE", "connection", "show"]
        running: true
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                // The type is last and has no ":", so cut at the last one
                saved = text.trim().split("\n")
                    .filter(l => l.endsWith(":802-11-wireless"))
                    .map(l => l.slice(0, l.lastIndexOf(":")))
                readLocks()
            }
        }
    }

        // --- Band lock of each saved network, one at a time ---
    property var lockQueue: []

    Process
    {
        id: lockReadProc
        property string name: ""
        onExited: readNextLock()
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const copy = Object.assign({}, bandLocks)
                copy[lockReadProc.name] = text.trim()
                bandLocks = copy
            }
        }
    }

    function readLocks()
    {
        lockQueue = saved.slice()
        readNextLock()
    }

    function readNextLock()
    {
        if (lockReadProc.running || lockQueue.length === 0) return
        const name = lockQueue[0]
        lockQueue = lockQueue.slice(1)
        lockReadProc.name = name
        lockReadProc.command = ["nmcli", "-g", "802-11-wireless.band", "connection", "show", name]
        lockReadProc.running = true
    }

        // --- Running a few nmcli commands in a row ---
    // On a failure: mark the network red and run the undo steps instead, so nothing is
    // left half-done (a failed new network leaves a profile, a failed band switch the band).
    // "-w 15": give up after 15 s instead of 90, so one stuck attempt can't block every click.
    property var steps: []
    property var undoSteps: []
    property bool undoing: false

    Process
    {
        id: stepProc
        onExited: (exitCode) =>
        {
            if (exitCode !== 0 && !undoing)
            {
                failed = connecting
                steps = undoSteps
                undoing = true
            }
            nextStep()
        }
    }

    function runSteps(ssid, commands, undo)
    {
        if (stepProc.running) return
        connecting = ssid
        failed = ""
        steps = commands
        undoSteps = undo
        undoing = false
        nextStep()
    }

    function nextStep()
    {
        if (steps.length === 0) { finishSteps(); return }
        stepProc.command = steps[0]
        steps = steps.slice(1)
        stepProc.running = true
    }

    function finishSteps()
    {
        steps = []
        undoSteps = []
        undoing = false
        connecting = ""
        savedProc.running = true        // also re-reads the locks
        scan()
    }

        // --- Connecting ---
    // Saved: set the band (if chosen), connect, then back to auto unless locked.
    // New open network: just connect. New secured network: connectWithPassword().
    function connect(ssid, band)
    {
        if (stepProc.running) return
        if (ssid === current && band === currentBand) return        // already there

        if (!saved.includes(ssid))
        {
            runSteps(ssid,
                     [["nmcli", "-w", "15", "device", "wifi", "connect", ssid]],
                     [["nmcli", "connection", "delete", "id", ssid]])
            return
        }

        const autoAgain = ["nmcli", "connection", "modify", ssid, "802-11-wireless.band", ""]
        const unlocked = !isLocked(ssid)

        const commands = []
        if (band) commands.push(["nmcli", "connection", "modify", ssid, "802-11-wireless.band", code(band)])
        commands.push(["nmcli", "-w", "15", "connection", "up", "id", ssid])
        if (band && unlocked) commands.push(autoAgain)

        runSteps(ssid, commands, band && unlocked ? [autoAgain] : [])
    }

    // Forget: delete the profile and its saved password
    function forget(ssid)
    {
        if (stepProc.running || !saved.includes(ssid)) return
        runSteps(ssid, [["nmcli", "connection", "delete", "id", ssid]], [])
    }

    // Disconnect from the current network
    function disconnect(ssid)
    {
        if (stepProc.running || ssid !== current) return
        runSteps(ssid, [["nmcli", "connection", "down", "id", ssid]], [])
    }

    // New secured network, after the password prompt. Wrong password: the undo deletes the profile.
    function connectWithPassword(ssid, password)
    {
        if (stepProc.running || password === "") return
        runSteps(ssid,
                 [["nmcli", "-w", "15", "device", "wifi", "connect", ssid, "password", password]],
                 [["nmcli", "connection", "delete", "id", ssid]])
    }

    // Lock the current network to its band, or unlock (auto)
    function toggleLock(ssid)
    {
        if (stepProc.running || ssid !== current || !currentBand) return
        runSteps(ssid,
                 [["nmcli", "connection", "modify", ssid, "802-11-wireless.band", isLocked(ssid) ? "" : code(currentBand)]],
                 [])
    }

    // Unlock any saved network, also ones you're not on
    function unlock(ssid)
    {
        if (stepProc.running || !isLocked(ssid)) return
        runSteps(ssid, [["nmcli", "connection", "modify", ssid, "802-11-wireless.band", ""]], [])
    }

    // The radio can be switched outside the shell too
    Timer
    {
        interval: 5000
        running: available
        repeat: true
        onTriggered: stateProc.running = true
    }
}
