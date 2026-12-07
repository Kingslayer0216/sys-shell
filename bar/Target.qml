import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs

Row
{
    id: root
    spacing: Theme.unit / 2

    HoverHandler { id: hover }

    KanjiLabel { text: "目標"; anchors.verticalCenter: parent.verticalCenter }
    Text
    {
        text: "TGT //"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter
    }
    ScrollText
    {
        text: ToplevelManager.activeToplevel?.title ?? "NO TARGET"
        color: ToplevelManager.activeToplevel ? Theme.text : Theme.warn
        width: Math.min(implicitWidth, 400)     // grows with the title, max 400 px
        scrolling: hover.hovered
        anchors.verticalCenter: parent.verticalCenter
    }
}