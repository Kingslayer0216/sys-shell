import QtQuick
import Quickshell
import qs.components
import qs.services
import qs

// The bar on a "media" screen (your top monitor): workspaces + the player, with
// cover, controls, time and a progress bar. Click the bar to jump, scroll to skip.
PanelWindow
{
    id: mediaBar
    anchors
    {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

    // Position doesn't update by itself: ask for it once a second, only while playing
    Timer
    {
        interval: 1000
        running: Media.playing && mediaBar.visible
        repeat: true
        onTriggered: Media.player?.positionChanged()
    }

        // --- Left module: workspaces ---
    WorkspaceModule
    {
        id: workspaces
        barScreen: mediaBar.screen
        anchors.left: parent.left
        anchors.leftMargin: Theme.unit
        anchors.verticalCenter: parent.verticalCenter
    }

        // --- Media module ---
    CutPanel
    {
        id: mediaPanel
        anchors.fill: media
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Media.playing ? Theme.active : Theme.line
    }

    Row
    {
        id: media
        anchors.left: workspaces.right
        anchors.leftMargin: Theme.unit * 5
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.unit

        HoverHandler { id: mediaHover }
        WheelHandler { onWheel: (event) => event.angleDelta.y > 0 ? Media.previous() : Media.next() }

        // Cover art, if the player sends one
        Image
        {
            visible: Media.artUrl !== ""
            source: Media.artUrl
            width: Theme.unit * 2.5
            height: width
            sourceSize.width: Theme.unit * 5
            sourceSize.height: Theme.unit * 5
            fillMode: Image.PreserveAspectCrop
            anchors.verticalCenter: parent.verticalCenter
        }

        KanjiLabel { text: Labels.get("music"); anchors.verticalCenter: parent.verticalCenter }

        // No player at all
        Text
        {
            visible: Media.player === null
            text: "NO SIGNAL"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }

        // --- Controls: ⏮ ⏯ ⏭ ---
        Row
        {
            visible: Media.player !== null
            spacing: Theme.unit
            anchors.verticalCenter: parent.verticalCenter

            Text
            {
                text: "⏮"
                color: prevHover.hovered ? Theme.active : Theme.text
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSize
                TapHandler { onTapped: Media.previous() }
                HoverHandler { id: prevHover; cursorShape: Qt.PointingHandCursor }
            }
            Text
            {
                text: Media.playing ? "⏸" : "▶"
                color: playHover.hovered ? Theme.active : Theme.info
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSize
                TapHandler { onTapped: Media.toggle() }
                HoverHandler { id: playHover; cursorShape: Qt.PointingHandCursor }
            }
            Text
            {
                text: "⏭"
                color: nextHover.hovered ? Theme.active : Theme.text
                font.family: Theme.fontIcon
                font.pixelSize: Theme.fontSize
                TapHandler { onTapped: Media.next() }
                HoverHandler { id: nextHover; cursorShape: Qt.PointingHandCursor }
            }
        }

        // Artist — Song
        ScrollText
        {
            visible: Media.player !== null
            text: Media.text
            color: Media.playing ? Theme.text : Theme.dim
            width: Math.min(implicitWidth, 500)
            scrolling: mediaHover.hovered
            anchors.verticalCenter: parent.verticalCenter
        }

        // --- Progress: click to jump (when the player allows it) ---
        Item
        {
            id: progress
            visible: Media.player !== null && Media.length > 0
            width: Theme.unit * 20
            height: Theme.unit * 2
            anchors.verticalCenter: parent.verticalCenter

            Rectangle       // track
            {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width
                height: 2
                color: Theme.line
            }
            Rectangle       // played part
            {
                anchors.verticalCenter: parent.verticalCenter
                width: parent.width * Math.min(1, Media.position / Media.length)
                height: 2
                color: Theme.active
            }

            TapHandler
            {
                enabled: Media.player?.canSeek ?? false
                onTapped: (point) => Media.player.position = point.position.x / progress.width * Media.length
            }
            HoverHandler { cursorShape: (Media.player?.canSeek ?? false) ? Qt.PointingHandCursor : Qt.ArrowCursor }
        }

        // 01:23 / 03:45
        Text
        {
            visible: Media.player !== null
            text: Media.time(Media.position) + " / " + Media.time(Media.length)
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            anchors.verticalCenter: parent.verticalCenter
        }

        // Which player: SPOTIFY, ZEN, MPV...
        Text
        {
            visible: Media.player !== null
            text: Media.playerName
            color: Theme.kanji
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
        }
    }

        // --- Connecting line ---
    Rectangle   // workspaces → media
    {
        anchors.left: workspaces.right
        anchors.right: mediaPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }
            // --- Capture button (right edge) ---
    CutPanel
    {
        id: capturePanel
        anchors.fill: captureButton
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    CaptureButton
    {
        id: captureButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter
    }
}
