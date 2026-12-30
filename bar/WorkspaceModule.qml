import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs

// Left module: SYS//HYPR-0X label + workspace buttons, in a cut-corner box.
// Used by every bar, so each screen shows its number and color.
Item
{
    id: root
    property var barScreen                                  // the screen this bar is on
    property int monitorIndex: Config.screenIndex(barScreen)
    property color monitorColor: Theme.monitorColors[monitorIndex] ?? Theme.active

    // The box is the row plus one unit of padding on each side
    implicitWidth: workspaceRow.implicitWidth + Theme.unit * 2
    implicitHeight: workspaceRow.implicitHeight + Theme.unit * 2

    CutPanel
    {
        id: panel
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
    }

    // Colored tick in the bottom-left corner
    Rectangle
    {
        anchors.left: panel.left
        anchors.bottom: panel.bottom
        width: 40
        height: 2
        color: root.monitorColor
    }

    Row
    {
        id: workspaceRow
        spacing: Theme.unit
        anchors.centerIn: parent

        Text
        {
            text: "SYS//HYPR-" + String(root.monitorIndex + 1).padStart(2, "0")
            color: root.monitorColor
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
            anchors.verticalCenter: parent.verticalCenter
        }

        KanjiLabel { text: Labels.get("work"); anchors.verticalCenter: parent.verticalCenter }

        Repeater
        {
            model: Hyprland.workspaces.values.filter(w => w.id > 0)
            delegate: WorkspaceButton {}
        }
    }
}