import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs

// Middle module: the active window's title. Long titles are cut and scroll on hover.
Row
{
    id: root
    spacing: Theme.unit / 2

    // How wide this module may be (set by the bar). The title shrinks to fit.
    property real maxWidth: 600

    HoverHandler { id: hover }

    KanjiLabel { id: kanji; text: "目標"; anchors.verticalCenter: parent.verticalCenter }
    Text
    {
        id: tgtLabel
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
        // At most 400 px, and never more than the room the bar gives us
        width: Math.max(0, Math.min(implicitWidth, 400,
                       root.maxWidth - kanji.width - tgtLabel.width - root.spacing * 2))
        scrolling: hover.hovered
        anchors.verticalCenter: parent.verticalCenter
    }
}
