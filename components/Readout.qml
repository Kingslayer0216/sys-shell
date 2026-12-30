import QtQuick
import qs

// One bar readout: kanji + label + value (+ an optional second value).
//   Readout { kanji: Labels.get("cpu"); label: "CPU"; value: "012%"; value2: "045°C" }
Row
{
    id: root
    property string kanji: ""
    property string label: ""
    property string value: ""
    property color valueColor: Theme.text
    property string value2: ""
    property color value2Color: Theme.text

    spacing: Theme.unit / 2

    KanjiLabel
    {
        visible: root.kanji !== ""
        text: root.kanji
        anchors.verticalCenter: parent.verticalCenter
    }
    Text
    {
        text: root.label
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
    Text
    {
        text: root.value
        color: root.valueColor
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
    Text
    {
        visible: root.value2 !== ""
        text: root.value2
        color: root.value2Color
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
}
