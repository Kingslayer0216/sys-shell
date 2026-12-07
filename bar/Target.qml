import QtQuick
import Quickshell
import Quickshell.Wayland
import qs

Row
{
    spacing: Theme.unit / 2

    Text
    {
        text: "目標"
        color: Theme.kanji
        font.family: Theme.fontJp
        font.pixelSize: Theme.fontSize - 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Theme.kanjiOffset
    }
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