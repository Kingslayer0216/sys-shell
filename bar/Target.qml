import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs
import qs.services

// Middle module: the active window's title. Long titles are cut and scroll on hover.
Row
{
    id: root
    spacing: Theme.unit / 2

    // How wide this module may be (set by the bar). The title shrinks to fit.
    property real maxWidth: 600
    signal clicked()                    // click the title: open the dashboard

    HoverHandler { id: hover }

    KanjiLabel { id: kanji; text: Labels.get("target"); anchors.verticalCenter: parent.verticalCenter }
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
        width: Math.max(0, Math.min(implicitWidth, 400,
                       root.maxWidth - (kanji.visible ? kanji.width + root.spacing : 0) - tgtLabel.width - root.spacing
                       - (media.visible ? media.width + root.spacing : 0)))
        scrolling: hover.hovered
        anchors.verticalCenter: parent.verticalCenter
        TapHandler { onTapped: root.clicked() }
    }
            // --- Media: only while a player exists ---
    Row
    {
        id: media
        visible: Media.player !== null
        spacing: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter

        // Scroll on it: up = previous track, down = next
        WheelHandler { onWheel: (event) => event.angleDelta.y > 0 ? Media.previous() : Media.next() }
        HoverHandler { id: mediaHover }

        Rectangle   // divider between the title and the song
        {
            width: 1
            height: Theme.unit * 2
            color: Theme.line
            anchors.verticalCenter: parent.verticalCenter
        }
        KanjiLabel { text: Labels.get("music"); anchors.verticalCenter: parent.verticalCenter }

        // Play / pause button
        Text
        {
            text: Media.playing ? "⏸" : "▶"
            color: playHover.hovered ? Theme.active : Theme.info
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter

            TapHandler { onTapped: Media.toggle() }
            HoverHandler { id: playHover; cursorShape: Qt.PointingHandCursor }
        }

        ScrollText
        {
            text: Media.text
            color: Media.playing ? Theme.text : Theme.dim     // paused = dimmed
            width: Math.min(implicitWidth, 300)
            scrolling: mediaHover.hovered
            anchors.verticalCenter: parent.verticalCenter
        }
    }
}
