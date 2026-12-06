import QtQuick
import Quickshell
import Quickshell.Bluetooth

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

            delegate: Text
            {
                required property var modelData

                width: parent.width
                text: (modelData.connected ? "▶ " : "  ")
                    + modelData.name
                    + (modelData.batteryAvailable ? "  " + Math.round(modelData.battery * 100) + "%" : "")
                color: modelData.connected ? Theme.info : Theme.text
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize

                MouseArea
                {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: modelData.connected ? modelData.disconnect() : modelData.connect()
                }
            }
        }
        // --- Wireless devices (2.4 GHz) ---
        Text
        {
            text: "DEVICES // 機器"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            visible: DeviceStats.headsetOn || DeviceStats.mouseOn
        }

        Gauge
        {
            width: parent.width
            visible: DeviceStats.headsetOn
            label: "G535" + (DeviceStats.headsetCharging ? " ⚡" : "")
            value: DeviceStats.headsetBattery
            lowIsBad: true
        }

        Gauge
        {
            width: parent.width
            visible: DeviceStats.mouseOn
            label: "AEROX 9" + (DeviceStats.mouseCharging ? " ⚡" : "")
            value: DeviceStats.mouseBattery
            lowIsBad: true
        }
        
    }
}