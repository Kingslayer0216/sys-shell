import QtQuick
import Quickshell
import Quickshell.Hyprland
import QtQuick.Shapes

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
        color: Theme.bg

        CutPanel
        {
            anchors.centerIn: parent
            width: 120
            height: 24
            stroke: Theme.warn
            cut: 5
        }

        SystemClock
        {
            id: clock
            precision: SystemClock.Seconds
        }

        Text
        {
            id: clockText
            color: Theme.info
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.right: parent.right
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
            anchors.right: clockText.left
            anchors.rightMargin: Theme.unit * 2
            anchors.verticalCenter: parent.verticalCenter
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