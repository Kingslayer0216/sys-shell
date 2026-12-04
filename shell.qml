import QtQuick 
import Quickshell 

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
        implicitHeight: 32
        color: "#0b0d12"
        SystemClock 
        {
            id: clock
            precision: SystemClock.Minutes
        }
            Text
            {
            text: Qt.formatDateTime(clock.date, "yyyy-MM-dd hh:mm")   
            color: "#00d9ff"
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            }
    }
}
