pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// LAPTOP: WIFI NETWORKS AROUND YOU
// Radio on/off, scanning, the network list, connecting, and band choice + lock per network.
// The connection you already HAVE lives in NetworkStats.qml.
// Only data in here, nothing visible.
Singleton
{
    // --- Radio on/off ---
    property bool enabled: false        // is the wifi radio on?

    // --- Networks around you ---
    // Each entry: { ssid, signal (0–100), band (the one in use / strongest),
    //               bands (all bands seen, e.g. ["2.4G", "5G"]), secure, inUse }
    // Connected network first, then strongest signal.
    property var networks: []

    // --- Networks NetworkManager remembers (they connect without a password) ---
    property var saved: []

    // --- Band locks per saved network: name → "" (auto), "bg" (2.4 GHz) or "a" (5 GHz) ---
    property var bandLocks: ({})

    // --- Connecting ---
    property string connecting: ""      // the network being worked on right now, "" = none
    property string failed: ""          // the last network that failed

    // Only does anything on machines with a wifi card (NetworkStats finds that out)
    readonly property bool available: NetworkStats.hasWifi

    // The current wifi network's name, or "" when on cable / offline
    readonly property string current: (NetworkStats.online && NetworkStats.netName !== "ETH") ? NetworkStats.netName : ""

    // The band you're on right now ("2.4G" / "5G" / "6G"): only from the network you're REALLY on
    readonly property string currentBand: networks.find(n => isOn(n))?.band ?? ""

    // --- Small helpers ---
    function code(band) { return band === "2.4G" ? "bg" : "a" }       // NetworkManager's names
    function isLocked(ssid) { return (bandLocks[ssid] ?? "") !== "" }

    // Really connected: in use according to the scan AND fully connected according to NetworkStats.
    // (While a connect attempt is still going, nmcli already marks that network "in use".)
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

        // --- Turning the radio on/off, then reading the real state back ---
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
        // -e no = no escaping. SSID is the LAST field, so a ":" inside a name can't break the split.
        command: ["nmcli", "-t", "-e", "no", "-f", "IN-USE,SIGNAL,FREQ,SECURITY,SSID", "device", "wifi", "list"]

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                // One entry per name. The same router often shows up several times
                // (2.4 + 5 GHz, mesh units), so we collect all its bands in one entry.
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

                    // The row shows the band you're ON; otherwise the strongest one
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
                // The type is last and has no ":" in it, so cut at the LAST ":"
                saved = text.trim().split("\n")
                    .filter(l => l.endsWith(":802-11-wireless"))
                    .map(l => l.slice(0, l.lastIndexOf(":")))
                readLocks()
            }
        }
    }

        // --- Reading each saved network's band lock, one at a time ---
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
    // Connecting can take up to three steps (set band, connect, set band back to auto).
    // runSteps() runs them one after another; if one fails, it stops and marks the network red.
    property var steps: []
    property bool cleanupOnFail: false      // true when trying a network that wasn't saved before

    Process
    {
        id: stepProc
        onExited: (exitCode) =>
        {
            if (exitCode !== 0)
            {
                failed = connecting
                if (cleanupOnFail)
                {
                    // nmcli saved a profile even though it failed: remove it again,
                    // so the network doesn't pretend to be "saved"
                    cleanupProc.command = ["nmcli", "connection", "delete", "id", failed]
                    cleanupProc.running = true
                    return
                }
                finishSteps()
                return
            }
            nextStep()
        }
    }

    Process
    {
        id: cleanupProc
        onExited: finishSteps()
    }

    function runSteps(ssid, commands)
    {
        if (stepProc.running) return
        connecting = ssid
        failed = ""
        steps = commands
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
        connecting = ""
        savedProc.running = true        // a new network may be saved now; also re-reads the locks
        scan()                          // refresh the list: lit band, ▶ and order
    }

        // --- Connecting, optionally on a chosen band ---
    // Saved network: set the band (if one was chosen), connect, and if it's NOT locked,
    //                set the band back to auto afterwards, so it stays free to roam.
    // New open network: just connect (no band choice: NetworkManager picks).
    // New secured networks need a password: that's the next step (input prompt).
    function connect(ssid, band)
    {
        if (stepProc.running) return
        if (ssid === current && band === currentBand) return        // already there

        if (!saved.includes(ssid))
        {
            cleanupOnFail = true
            runSteps(ssid, [["nmcli", "device", "wifi", "connect", ssid]])
            return
        }
        cleanupOnFail = false

        const commands = []
        if (band) commands.push(["nmcli", "connection", "modify", ssid, "802-11-wireless.band", code(band)])
        commands.push(["nmcli", "connection", "up", "id", ssid])
        if (band && !isLocked(ssid))
            commands.push(["nmcli", "connection", "modify", ssid, "802-11-wireless.band", ""])
        runSteps(ssid, commands)
    }

    // LOCK: keep the network you're ON on its current band, or unlock (auto).
    // Only for the current network: that's the one where we know which band to lock to.
    function toggleLock(ssid)
    {
        if (stepProc.running || ssid !== current || !currentBand) return
        cleanupOnFail = false
        runSteps(ssid, [["nmcli", "connection", "modify", ssid,
                         "802-11-wireless.band", isLocked(ssid) ? "" : code(currentBand)]])
    }

    // Keep the radio state fresh (it can be changed outside the shell too)
    Timer
    {
        interval: 5000
        running: available
        repeat: true
        onTriggered: stateProc.running = true
    }
}
