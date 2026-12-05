import QtQuick
import Quickshell
import Quickshell.Hyprland

ShellRoot
{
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

        SystemClock
        {
            id: clock
            precision: SystemClock.Seconds
        }

        // --- Right module: readouts + clock ---
        CutPanel
        {
            anchors.left: status.left
            anchors.right: clockText.right
            anchors.top: clockText.top
            anchors.bottom: clockText.bottom
            anchors.margins: -Theme.unit
            fill: Theme.bg
            stroke: Theme.line
        }

        Text
        {
            id: clockText
            color: Theme.info
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.right: parent.right
            anchors.rightMargin: Theme.unit * 2
            anchors.verticalCenter: parent.verticalCenter
            text:
            {
                if (clock.date.getSeconds() % 2 === 0)
                {
                    return Qt.formatDateTime(clock.date, "yyyy-MM-dd hh mm")
                }
                else
                {
                    return Qt.formatDateTime(clock.date, "yyyy-MM-dd hh:mm")
                }
            }
        }

        Status
        {
            id: status
            anchors.right: clockText.left
            anchors.rightMargin: Theme.unit * 2
            anchors.verticalCenter: parent.verticalCenter
        }

        // --- Left module: workspaces ---
        CutPanel
        {
            anchors.fill: workspaceRow
            anchors.margins: -Theme.unit
            fill: Theme.bg
            stroke: Theme.line
        }

        Row
        {
            id: workspaceRow
            spacing: Theme.unit
            anchors.left: parent.left
            anchors.leftMargin: Theme.unit * 2
            anchors.verticalCenter: parent.verticalCenter

            Repeater
            {
                model: Hyprland.workspaces
                delegate: WorkspaceButton {}
            }
        }
    }
}
