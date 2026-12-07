import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs

Row
{
    spacing: Theme.unit / 2

    KanjiLabel { text: "目標"; anchors.verticalCenter: parent.verticalCenter }
    Text
    {
        text: "TGT //"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
    Text
    {
        text: ToplevelManager.activeToplevel?.title ?? "NO TARGET"
        color: ToplevelManager.activeToplevel ? Theme.text : Theme.warn
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, 400)
        elide: Text.ElideRight
    }
}