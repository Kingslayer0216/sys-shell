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

        Shape  
        {
            width:40
            height: 20
            anchors.centerIn: parent
            ShapePath 
            {
                fillColor: Theme.active
                strokeColor: Theme.line
                strokeWidth: 1
                startX: 5; startY: 0        // start: top, after the cut
                PathLine { x: 40; y: 0 }    // top-right corner
                PathLine { x: 40; y: 15 }   // down the right side  
                PathLine { x: 35; y: 20 }   // diagonal cut, bottom-right
                PathLine { x: 0; y: 20 }    // bottom-left corner
                PathLine { x: 0; y: 5 }     // up the left side
                PathLine { x: 5; y: 0 }     // diagonal cut, back to start
            }
        }

        SystemClock
        {
            id: clock
            precision: SystemClock.Seconds
        }

        Text
        {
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