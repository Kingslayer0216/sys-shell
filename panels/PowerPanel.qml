import QtQuick
import Quickshell
import qs
import qs.components
import qs.services

PopupWindow
{
    id: root
    implicitWidth: 260
    implicitHeight: header.height + content.height + Theme.unit * 6
    color: "transparent"

    // Ask the devices for fresh numbers when the panel opens
    onVisibleChanged: if (visible) DeviceStats.refresh()

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Text
    {
        id: header
        text: "POWER // 電源"
        color: Theme.active
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: Theme.unit * 2
    }

    Column
    {
        id: content
        anchors.top: header.bottom
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Text
        {
            visible: DeviceStats.devices.length === 0
            text: "NO DEVICES"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        Repeater
        {
            model: DeviceStats.devices
            delegate: Gauge
            {
                required property var modelData
                width: content.width
                label: modelData.name.toUpperCase() + (modelData.charging ? " ⚡" : "")
                value: modelData.battery
                lowIsBad: true
            }
        }
    }
}