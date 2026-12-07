import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs

PopupWindow
{
    property var adapter: Bluetooth.defaultAdapter
    onVisibleChanged: if (visible) DeviceStats.refresh()

    implicitWidth: 300
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Column
    {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Text
        {
            text: "COMMS // 通信"
            color: Theme.active
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
        }
        // --- Bluetooth on/off ---
        Row
        {
            spacing: Theme.unit

            Item
            {
                width: Theme.unit * 6
                height: Theme.unit * 3

                CutPanel
                {
                    anchors.fill: parent
                    fill: adapter?.enabled ? Theme.active : Theme.panel
                    stroke: Theme.line
                    cut: 5
                }
                Text
                {
                    anchors.centerIn: parent
                    text: "BT"
                    color: adapter?.enabled ? Theme.bg : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }
                MouseArea
                {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (adapter) adapter.enabled = !adapter.enabled
                }
            }

            Text
            {
                text: "無線"
                color: adapter?.enabled ? Theme.kanji : Theme.line
                font.family: Theme.fontJp
                font.pixelSize: Theme.fontSize - 2
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Theme.kanjiOffset
            }
        }

        // --- Paired devices ---
        Repeater
        {
            model: Bluetooth.devices.values.filter(d => d.paired)

            delegate: Row
            {
                required property var modelData
                property int battery: Math.round(modelData.battery * 100)
                property color levelColor: battery < 15 ? Theme.warn
                                         : battery < 30 ? Theme.active
                                         : Theme.ok
                spacing: Theme.unit

                // Click anywhere on the row to connect / disconnect
                TapHandler { onTapped: modelData.connected ? modelData.disconnect() : modelData.connect() }
                HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

                Text
                {
                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: (modelData.connected ? "▶ " : "  ") + modelData.name.toUpperCase()
                        color: modelData.connected ? Theme.info : Theme.text
                        scrolling: rowHover.hovered
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    width: Theme.unit * 14
                    elide: Text.ElideRight
                    color: modelData.connected ? Theme.info : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text
                {
                    text: "BT"
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                RingGauge
                {
                    visible: modelData.connected && modelData.batteryAvailable
                    value: parent.battery
                    color: parent.levelColor
                }
            }
        }
            // --- Wireless devices (2.4 GHz) ---
        Text
        {
            text: "2.4G // 機器"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            visible: dongleRepeater.count > 0
        }

        Repeater
        {
            id: dongleRepeater
            // BT devices are already in the list above, so skip them here
           
            model: DeviceStats.devices.filter(d => d.source !== "bluetooth")

             delegate: Row
            {
                required property var modelData
                property color levelColor: modelData.battery < 15 ? Theme.warn
                                         : modelData.battery < 30 ? Theme.active
                                         : Theme.ok
                spacing: Theme.unit

                Text
                {
                    text: "▶ " + modelData.name.toUpperCase()
                    width: Theme.unit * 14      // fixed width, so the columns line up
                    elide: Text.ElideRight
                    color: Theme.info
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text
                {
                    text: "2.4G"
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                RingGauge
                {
                    value: modelData.battery
                    color: parent.levelColor
                }
                Text
                {
                    visible: modelData.charging
                    text: "⚡"
                    color: Theme.ok
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
            }
        }
    }
}
