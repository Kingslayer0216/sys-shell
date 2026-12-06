import QtQuick
import Quickshell

PopupWindow
{
    implicitWidth: 260
    implicitHeight: 160
    color: "transparent"

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Text
    {
        text: "MONITOR // 監視"
        color: Theme.active
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        font.letterSpacing: 2
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: Theme.unit * 2
    }
    
}