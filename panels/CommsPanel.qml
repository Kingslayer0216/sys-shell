import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs

PopupWindow
{
    id: root
    
    property var adapter: Bluetooth.defaultAdapter
    property int tab: 0         // 0 = BT, 1 = 2.4G, 2 = WIFI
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

            // --- Tabs ---
        Row
        {
            spacing: Theme.unit
            CutButton { text: "BT";   selected: root.tab === 0; onClicked: root.tab = 0 }
            CutButton { text: "2.4G"; selected: root.tab === 1; onClicked: root.tab = 1 }
            CutButton { text: "WIFI"; visible: NetworkStats.hasWifi; selected: root.tab === 2; onClicked: root.tab = 2 }
        }

            // --- BT tab ---
        Column
        {
            visible: root.tab === 0
            width: parent.width
            spacing: Theme.unit

            Row
            {
                spacing: Theme.unit
                CutButton
                {
                    text: root.adapter?.enabled ? "ON" : "OFF"
                    selected: root.adapter?.enabled ?? false
                    onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
                }
                Text
                {
                    text: "無線"
                    color: root.adapter?.enabled ? Theme.kanji : Theme.line
                    font.family: Theme.fontJp
                    font.pixelSize: Theme.fontSize - 2
                    anchors.verticalCenter: parent.verticalCenter
                    anchors.verticalCenterOffset: Theme.kanjiOffset
                }
            }

            Text
            {
                visible: btRepeater.count === 0
                text: "NO PAIRED DEVICES"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            Repeater
            {
                id: btRepeater
                model: Bluetooth.devices.values.filter(d => d.paired)

                delegate: Row
                {
                    required property var modelData
                    property int battery: Math.round(modelData.battery * 100)
                    property color levelColor: battery < 15 ? Theme.warn
                                             : battery < 30 ? Theme.active
                                             : Theme.ok
                    spacing: Theme.unit

                    TapHandler { onTapped: modelData.connected ? modelData.disconnect() : modelData.connect() }
                    HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }

                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: (modelData.connected ? "▶ " : "  ") + modelData.name.toUpperCase()
                        color: modelData.connected ? Theme.info : Theme.text
                        scrolling: rowHover.hovered
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text
                    {
                        text: "BT" + (DeviceStats.btVersions[modelData.address] ? " " + DeviceStats.btVersions[modelData.address] : "")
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
        }

            // --- 2.4G tab ---
        Column
        {
            visible: root.tab === 1
            width: parent.width
            spacing: Theme.unit

            Text
            {
                visible: dongleRepeater.count === 0
                text: "NO DEVICES"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            Repeater
            {
                id: dongleRepeater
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
                        width: Theme.unit * 14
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

            // --- WIFI tab (next step) ---
        Column
        {
            visible: root.tab === 2
            width: parent.width
            spacing: Theme.unit

            Text
            {
                text: "NO DATA"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }
    }
}