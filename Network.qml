import QtQuick
import Quickshell

// Only the display. All data comes from NetworkStats.
Row
{
    spacing: Theme.unit / 2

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
        text: NetworkStats.netName
        color: NetworkStats.online ? Theme.text : Theme.warn
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }

    Text
    {
        text: speedHover.containsMouse
            ? "LINK " + NetworkStats.linkSpeed + "Mb"
            : "↓" + NetworkStats.formatSpeed(NetworkStats.rxSpeed).padStart(5)
              + " ↑" + NetworkStats.formatSpeed(NetworkStats.txSpeed).padStart(5)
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
        text: vpnHover.containsMouse && NetworkStats.vpn ? "VPN " + NetworkStats.vpnName : "VPN"
        color: NetworkStats.vpn ? Theme.info : Theme.line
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
