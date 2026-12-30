import QtQuick
import Quickshell
import qs.services
import qs.components
import qs

// Only the display. All data comes from NetworkStats.
Row
{
    spacing: Theme.unit / 2

    property bool compact: false

    Readout
    {
        kanji: Labels.get("net"); label: "NET"
        value: NetworkStats.netName
        valueColor: NetworkStats.online ? Theme.text : Theme.warn
        anchors.verticalCenter: parent.verticalCenter
    }

    Text
    {
        visible: !compact
        text: speedHover.hovered
            ? "LINK " + NetworkStats.linkSpeed + "Mb"
            : "↓" + NetworkStats.formatSpeed(NetworkStats.rxSpeed).padStart(5)
              + " ↑" + NetworkStats.formatSpeed(NetworkStats.txSpeed).padStart(5)
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
        HoverHandler { id: speedHover }
    }

    Text
    {
        visible: !compact
        text: vpnHover.hovered && NetworkStats.vpn ? "VPN " + NetworkStats.vpnName : "VPN"
        color: NetworkStats.vpn ? Theme.info : Theme.line
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
        HoverHandler { id: vpnHover }
    }
    // --- Link quality ---
    Text
    {
        property color qColor: NetworkStats.quality === "GOOD" ? Theme.ok
                            : NetworkStats.quality === "SLOW" ? Theme.active
                            : Theme.warn
        text: "LINK " + NetworkStats.quality + " " + String(NetworkStats.ping).padStart(3, "0") + "ms"
        color: qColor
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
}
