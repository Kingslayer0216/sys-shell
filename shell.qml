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
        implicitHeight: Theme.barHeight
        color: Theme.Bg
        SystemClock 
        {
            id: clock
            precision: SystemClock.Seconds
        }
            Text
            {
            color: Theme.Info
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            text:  
            {
                if (clock.date.getSeconds() % 2 === 0) 
                {
                   return  Qt.formatDateTime(clock.date, "yyyy-MM-dd hh mm")
                } 
                else 
                {
                    return  Qt.formatDateTime(clock.date, "yyyy-MM-dd hh:mm")
                }
            }
        }
    }
}