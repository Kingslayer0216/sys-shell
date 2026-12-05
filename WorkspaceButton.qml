import QtQuick
import Quickshell
import Quickshell.Hyprland

Rectangle
{
    required property var modelData
    id: workspaceButton
    width: Theme.unit * 2
    height: Theme.unit * 2
    color: modelData.active ? Theme.active : Theme.panel
    radius: Theme.unit / 2
    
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