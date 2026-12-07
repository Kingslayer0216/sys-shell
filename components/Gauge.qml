import qs
import QtQuick

Item
{
    id: root

    // --- Settings, chosen by whoever uses the gauge ---
    property string label: ""
    property real value: 0              // how full the bar is, 0–100
    property string valueText: String(Math.round(value)).padStart(3, "0") + "%"
    property real caution: 70           // orange from here
    property real warning: 90           // red from here
    property color barColor: lowIsBad
        ? (value < 15 ? Theme.warn : value < 30 ? Theme.active : Theme.ok)
        : (value > warning ? Theme.warn : value > caution ? Theme.active : Theme.info)
    property bool lowIsBad: false       // true for batteries: low = red
    implicitHeight: labelText.height + 3 + 4    // text + gap + bar

    // Label on the left
    Text
    {
        id: labelText
        text: root.label
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.left: parent.left
        anchors.top: parent.top
    }

    // Number on the right
    Text
    {
        text: root.valueText
        color: (lowIsBad ? root.value < 30 : root.value > root.caution) ? root.barColor : Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.right: parent.right
        anchors.top: parent.top
    }

    // The empty track
    Rectangle
    { 
        id: track
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.bottom: parent.bottom
        height: 4
        color: Theme.panel
    }

    // The filled part
    Rectangle
    {
        anchors.left: track.left
        anchors.top: track.top
        height: 4
        width: track.width * Math.min(root.value, 100) / 100
        color: root.barColor

        Behavior on width
        {
            NumberAnimation { duration: 300 }
        }
    }
}