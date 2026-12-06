import QtQuick
import Quickshell

PanelWindow
{
    anchors
    {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    CutPanel
    {
        anchors.fill: label
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Text
    {
        id: label
        text: "TELEMETRY // 計測"
        color: Theme.info
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.letterSpacing: 2
        anchors.centerIn: parent
    }
}