import qs
import QtQuick
import Quickshell
import Quickshell.Hyprland

Item
{
    id: workspaceButton
    required property var modelData
        // Which color this workspace's monitor has (orange if unknown)
    property color monitorColor: Theme.monitorColors[Config.screenIndexByName(modelData.monitor?.name)] ?? Theme.active
    width: Theme.unit * 3
    height: Theme.unit * 2

    CutPanel
    {
        anchors.fill: parent
        fill: modelData.active ? workspaceButton.monitorColor : Theme.panel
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
