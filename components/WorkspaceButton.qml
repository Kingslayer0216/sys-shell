import qs
import QtQuick
import Quickshell
import Quickshell.Hyprland

Item
{
    required property var modelData
    id: workspaceButton
    width: Theme.unit * 3
    height: Theme.unit * 2

    CutPanel
    {
        anchors.fill: parent
        fill: modelData.active ? Theme.active : Theme.panel
        stroke: Theme.line
        cut: 5
    }

    Text
    {
        anchors.centerIn: parent
        color: modelData.active ? Theme.panel : Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        text: modelData.id
    }

    MouseArea
    {
        anchors.fill: parent
        onClicked:
        {
            Hyprland.dispatch("workspace "+ modelData.id)
        }
    }
}