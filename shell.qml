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
            precision: SystemClock.Seconds
        }
            Text
            {
            color: "#00d9ff"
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