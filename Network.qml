import QtQuick
import Quickshell
import Quickshell.Io

Row
{
    spacing: Theme.unit / 2
    property string netName: "..."
    property bool online: false
    property bool vpn: false
    property string vpnName: ""
    property real lastRx: 0
    property real lastTx: 0
    property real rxSpeed: 0    // bytes per second, down
    property real txSpeed: 0    // bytes per second, up
    property string netDevice: ""

    function formatSpeed(bytes)
    {
        if (bytes >= 1000000) return (bytes / 1000000).toFixed(1) + "M"
        if (bytes >= 1000) return Math.round(bytes / 1000) + "K"
        return Math.round(bytes) + "B"
    }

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
                for (const line of text.trim().split("\n"))
                {
                    const [type, state, name, device] = line.split(":")
                    if (type === "tun" && state.startsWith("connected")) { vpnFound = true; vpnFoundName = name }
                    if (state !== "connected" || found) continue
                    if (type === "ethernet") { found = "ETH"; foundDevice = device }
                    else if (type === "wifi") { found = name; foundDevice = device }
                }
                netName = found || "NO LINK"
                online = found !== ""
                vpn = vpnFound
                vpnName = vpnFoundName
                netDevice = foundDevice
            }
        }
    }

    Timer
    {
        interval: 5000
        running: true
        repeat: true
        onTriggered: netProc.running = true
    }

    Text
    {
        text: "通信"
        color: Theme.kanji
        font.family: Theme.fontJp
        font.pixelSize: Theme.fontSize - 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Theme.kanjiOffset
    }

    Text
    {
        text: "NET"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }

    Text
    {
        text: netName
        color: online ? Theme.text : Theme.warn
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }

    Text
    {
        text: speedHover.containsMouse
            ? "LINK " + linkSpeedFile.text().trim() + "Mb"
            : "↓" + formatSpeed(rxSpeed).padStart(5) + " ↑" + formatSpeed(txSpeed).padStart(5)
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter

        MouseArea
        {
            id: speedHover
            anchors.fill: parent
            hoverEnabled: true
        }
    }

    Text
    {
        text: vpnHover.containsMouse && vpn ? "VPN " + vpnName : "VPN"
        color: vpn ? Theme.info : Theme.line
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter

        MouseArea
        {
            id: vpnHover
            anchors.fill: parent
            hoverEnabled: true
        }
    }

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

    FileView
    {
        id: linkSpeedFile
        path: netDevice ? "/sys/class/net/" + netDevice + "/speed" : ""
    }

    Timer
    {
        interval: 1000
        running: true
        repeat: true
        onTriggered: netDev.reload()
    }
}
