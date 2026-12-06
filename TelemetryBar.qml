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

    Telemetry
    {
       id: label
       anchors.centerIn: parent
    }
}