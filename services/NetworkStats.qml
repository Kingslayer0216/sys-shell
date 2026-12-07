pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

    // Reads all network data ONCE. Use NetworkStats.netName, NetworkStats.rxSpeed, etc.
    // Only data in here, nothing visible.
Singleton
{
    property string netName: "..."
    property bool online: false
    property bool vpn: false
    property string vpnName: ""
    property string netDevice: ""
    property int linkSpeed: 0       // Mbit/s the cable/wifi can do
    property int ping: 0            // ms
    property int loss: 0            // % packet loss
    property string quality:
    !online ? "DOWN"
    : loss >= 100 ? "DOWN"
    : (loss > 5 || ping > 150) ? "BAD"
    : ping > 60 ? "SLOW"
    : "GOOD"

    property real rxSpeed: 0        // bytes per second, down
    property real txSpeed: 0        // bytes per second, up
    property real lastRx: 0
    property real lastTx: 0
    property bool wifiOn: false
    property bool hasWifi: false
    // Turns bytes per second into short text like 2.5M, 120K, 512B
    function formatSpeed(bytes)
    {
        if (bytes >= 1000000) return (bytes / 1000000).toFixed(1) + "M"
        if (bytes >= 1000) return Math.round(bytes / 1000) + "K"
        return Math.round(bytes) + "B"
    }

        // --- Connection type, VPN, device name (nmcli, every 5 s) ---
    Process
    {
        id: netProc
        running: true
        command: ["nmcli", "-t", "-f", "TYPE,STATE,CONNECTION,DEVICE", "device"]

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                let found = ""
                let vpnFound = false
                let vpnFoundName = ""
                let foundDevice = ""
                let wifiFound = false
                for (const line of text.trim().split("\n"))
                {
                    const [type, state, name, device] = line.split(":")
                    if (type === "wifi") wifiFound = true
                    if (type === "tun" && state.startsWith("connected")) { vpnFound = true; vpnFoundName = name }
                    if (state !== "connected" || found) continue
                    if (type === "ethernet") { found = "ETH"; foundDevice = device }
                    else if (type === "wifi") { found = name; foundDevice = device }
                }
                hasWifi = wifiFound
                netName = found || "NO LINK"
                online = found !== ""
                vpn = vpnFound
                vpnName = vpnFoundName
                netDevice = foundDevice
            }
        }
    }

        // --- Wifi radio on/off ---
    Process
    {
        id: wifiStateProc
        command: ["nmcli", "radio", "wifi"]
        running: true                       // read once at startup
        stdout: StdioCollector
        {
            onStreamFinished: wifiOn = text.trim() === "enabled"
        }
    }

    Process
    {
        id: wifiSetProc
        onExited: wifiStateProc.running = true
    }

    function setWifi(on)
    {
        wifiSetProc.command = ["nmcli", "radio", "wifi", on ? "on" : "off"]
        wifiSetProc.running = true
    }

    Timer
    {
        interval: 5000
        running: true
        repeat: true
        onTriggered:
        {
            netProc.running = true
            linkSpeedFile.reload()
            wifiStateProc.running = true
        }
    }

    // --- Link speed (what the connection can do) ---
    FileView
    {
        id: linkSpeedFile
        path: netDevice ? "/sys/class/net/" + netDevice + "/speed" : ""
        onLoaded: linkSpeed = parseInt(text()) || 0
    }

    // --- Live traffic (every 1 s) ---
    FileView
    {
        id: netDev
        path: "/proc/net/dev"
        onLoaded:
        {
            let rx = 0
            let tx = 0
            for (const line of netDev.text().split("\n").slice(2))
            {
                const [iface, data] = line.trim().split(":")
                if (!data || !/^(en|eth|wl)/.test(iface)) continue
                const fields = data.trim().split(/\s+/)
                rx += parseInt(fields[0])
                tx += parseInt(fields[8])
            }
            if (lastRx > 0)
            {
                rxSpeed = rx - lastRx
                txSpeed = tx - lastTx
            }
            lastRx = rx
            lastTx = tx
        }
    }

    Timer
    {
        interval: 1000
        running: true
        repeat: true
        onTriggered: netDev.reload()
    }

    Process
    {
        id: pingProc
        command: ["ping", "-c", "3", "-i", "0.3", "-W", "1", "1.1.1.1"]
        running: true

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const lossMatch = text.match(/(\d+)% packet loss/)
                const rttMatch = text.match(/= [\d.]+\/([\d.]+)\//)
                loss = lossMatch ? parseInt(lossMatch[1]) : 100
                ping = rttMatch ? Math.round(parseFloat(rttMatch[1])) : 0
            }
        }
    }

    Timer
    {
        interval: 10000
        running: true
        repeat: true
        onTriggered: pingProc.running = true
    }
}
