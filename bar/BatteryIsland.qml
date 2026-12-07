import QtQuick
import Quickshell
import qs.services
import qs

Row
{
    id: root
    signal clicked()

    TapHandler { onTapped: root.clicked() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    
    spacing: Theme.unit * 1.5

    // Picks an icon character for each device type
    function iconFor(type)
    {
        if (type === "headset") return "\u{F02CB}"      // headphones
        if (type === "mouse") return "\u{F037D}"        // mouse
        if (type === "keyboard") return "\u{F030C}"     // keyboard
        if (type === "controller") return "\u{F0297}"   // gamepad
        if (type === "phone") return "\u{F011C}"        // cellphone
        if (type === "laptop") return "\u{F0322}"       // laptop
        return "\u{F0FB0}"                              // generic device
    }

    Text
    {
        text: "電源"
        color: Theme.kanji
        font.family: Theme.fontJp
        font.pixelSize: Theme.fontSize - 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Theme.kanjiOffset
    }

    Repeater
    {
        model: DeviceStats.devices

        delegate: Row
        {
            required property var modelData
            property color levelColor: modelData.battery < 15 ? Theme.warn
                                     : modelData.battery < 30 ? Theme.active
                                     : Theme.ok
            spacing: Theme.unit / 2
            anchors.verticalCenter: parent.verticalCenter

            Text
            {
                text: iconFor(modelData.type)
                color: parent.levelColor
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSize + 2
                anchors.verticalCenter: parent.verticalCenter
            }
            Text
            {
                text: String(modelData.battery).padStart(3, "0") + "%"
                color: modelData.battery < 30 ? parent.levelColor : Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                anchors.verticalCenter: parent.verticalCenter
            }
        }
    }
}