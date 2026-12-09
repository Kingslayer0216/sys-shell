pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// LAPTOP: WIFI NETWORKS AROUND YOU (untested)
// Radio on/off, scanning, the network list, and (next step) connecting.
// The connection you already HAVE lives in NetworkStats.qml.
// Only data in here, nothing visible.
Singleton
{
    // --- Radio on/off ---
    property bool enabled: false        // is the wifi radio on?

    // --- Networks around you ---
    // Each entry: { ssid, signal (0–100), band ("2.4G" / "5G" / "6G"), secure, inUse }
    // Connected network first, then strongest signal.
    property var networks: []

    // Only does anything on machines with a wifi card (NetworkStats finds that out)
    readonly property bool available: NetworkStats.hasWifi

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
                const byName = {}       // one entry per name, keeping the best access point
                for (const line of text.trim().split("\n"))
                {
                    const parts = line.split(":")
                    if (parts.length < 5) continue
                    const [inUse, signal, freq, security] = parts
                    const ssid = parts.slice(4).join(":")       // put back any ":" from the name
                    if (!ssid) continue                         // hidden networks have no name

                    const mhz = parseInt(freq)                  // "5180 MHz" → 5180
                    const net = {
                        ssid: ssid,
                        signal: parseInt(signal) || 0,
                        band: mhz >= 5925 ? "6G" : mhz >= 5000 ? "5G" : "2.4G",
                        secure: security !== "" && security !== "--",
                        inUse: inUse === "*"
                    }
                    // Same router often shows up several times (2.4 + 5 GHz, mesh units):
                    // keep the connected one, otherwise the strongest
                    const old = byName[ssid]
                    if (!old || net.inUse || (!old.inUse && net.signal > old.signal))
                        byName[ssid] = net
                }

                networks = Object.values(byName)
                    .sort((a, b) => (b.inUse - a.inUse) || (b.signal - a.signal))

                console.log("wifi:", JSON.stringify(networks))     // TEST: remove later
            }
        }
    }

    function scan()
    {
        if (available && enabled && !scanProc.running) scanProc.running = true
    }

    // Keep the radio state fresh (it can be changed outside the shell too)
    Timer
    {
        interval: 5000
        running: available
        repeat: true
        onTriggered: stateProc.running = true
    }

    // TEST: scan once, 3 s after startup (remove later)
    Timer { interval: 3000; running: true; onTriggered: scan() }
}
