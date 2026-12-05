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
        color: Theme.bg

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
                delegate: Rectangle
                {
                    width: Theme.unit * 2
                    height: Theme.unit * 2
                    color: modelData.active ? Theme.active : Theme.panel
                    radius: Theme.unit / 2

                    Text
                    {
                        anchors.centerIn: parent
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        text: modelData.id
                    }
                    MouseArea
                    {
                        anchors.fill: parent
                        onClicked:
                        {
                            Hyprland.dispatch("workspace " + modelData.id)
                        }
                    }
                }
            }
        }
    }
}