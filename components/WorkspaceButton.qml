import qs
import QtQuick
import Quickshell
import Quickshell.Hyprland

// One workspace in the bar. Orange when active, click to switch to it.
Item
{
    id: workspaceButton
    required property var modelData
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

    TapHandler { onTapped: Hyprland.dispatch("workspace " + modelData.id) }
    HoverHandler { cursorShape: Qt.PointingHandCursor }
}
