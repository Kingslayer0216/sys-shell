import QtQuick
import Quickshell
import Quickshell.Io
import qs.components
import qs.services
import qs

// Dashboard MEDIA tab: what's playing, big, with a live spectrum analyzer.
// The analyzer is cava reading the PC's sound; it only runs while this tab is
// open and something plays, so it costs nothing otherwise.
Column
{
    id: root
    width: parent ? parent.width : 0
    spacing: Theme.unit * 2

    property int bands: 32                      // bars in the analyzer (matches scripts/cava.conf)
    property var levels: []                     // 0–100 per bar, from cava
    property int spectrumHeight: Theme.unit * 14

    // Position doesn't update by itself: ask once a second while playing
    Timer
    {
        interval: 1000
        running: Media.playing
        repeat: true
        onTriggered: Media.player?.positionChanged()
    }

        // --- cava: one line per frame, "12;40;77;...;" ---
    Process
    {
        running: Media.playing
        // stdbuf -o0: send every frame right away. Writing to a program instead of
        // a terminal, cava would otherwise save them up and send them in big chunks.
        command: ["sh", "-c", "command -v cava >/dev/null && exec stdbuf -o0 cava -p \"$0\"",
                  Quickshell.shellDir + "/scripts/cava.conf"]
        stdout: SplitParser
        {
            onRead: (line) => root.levels = line.split(";").filter(v => v !== "").map(Number)
        }
        stderr: StdioCollector { onStreamFinished: if (text !== "") console.warn("cava:", text) }
        onExited: (code) => console.log("cava: ended with code", code)
        onRunningChanged:
        {
            console.log("cava: running", running)
            if (!running) root.levels = []      // paused: bars drop
        }
    }

    // --- Now playing: cover + info + controls ---
    Row
    {
        spacing: Theme.unit * 2

        // Cover art in a HUD frame
        Item
        {
            width: Theme.unit * 17
            height: width

            CutPanel
            {
                anchors.fill: parent
                fill: Theme.panel
                stroke: Media.playing ? Theme.active : Theme.line
                cut: 10
            }
            Image
            {
                anchors.fill: parent
                anchors.margins: Theme.unit
                visible: Media.artUrl !== ""
                source: Media.artUrl
                sourceSize.width: Theme.unit * 30
                sourceSize.height: Theme.unit * 30
                fillMode: Image.PreserveAspectCrop
            }
            Text
            {
                anchors.centerIn: parent
                visible: Media.artUrl === ""
                text: Media.player ? "NO ART" : "NO SIGNAL"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        Column
        {
            width: root.width - Theme.unit * 19
            spacing: Theme.unit
            anchors.verticalCenter: parent.verticalCenter

            // Player name: SPOTIFY, ZEN...
            Text
            {
                text: Media.player ? Media.playerName + (Media.playing ? " // PLAYING" : " // PAUSED")
                                   : "NO PLAYER"
                color: Media.playing ? Theme.ok : Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.letterSpacing: 2
            }
            Text
            {
                width: parent.width
                text: Media.title || "—"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 8
                elide: Text.ElideRight
            }
            Text
            {
                width: parent.width
                visible: Media.artist !== ""
                text: Media.artist
                color: Theme.info
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
                elide: Text.ElideRight
            }

            // --- Controls ---
            Row
            {
                visible: Media.player !== null
                spacing: Theme.unit / 2

                CutButton { text: "⏮ PREV"; onClicked: Media.previous() }
                CutButton
                {
                    text: Media.playing ? "⏸ PAUSE" : "▶ PLAY"
                    selected: Media.playing
                    onClicked: Media.toggle()
                }
                CutButton { text: "NEXT ⏭"; onClicked: Media.next() }
            }

            // --- Progress: click to jump ---
            Item
            {
                id: progress
                visible: Media.player !== null && Media.length > 0
                width: parent.width
                height: Theme.unit * 2

                Rectangle
                {
                    anchors.verticalCenter: parent.verticalCenter
                    width: parent.width
                    height: 2
                    color: Theme.line
                }
                Rectangle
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
            }
            Text
            {
                visible: progress.visible
                text: Media.time(Media.position) + " / " + Media.time(Media.length)
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }
    }

    // --- Spectrum analyzer ---
    Item
    {
        width: root.width
        height: root.spectrumHeight + Theme.unit * 3

        Text
        {
            id: spectrumTitle
            text: Labels.title("SPECTRUM", "music")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 1
            font.letterSpacing: 2
        }

        Item
        {
            id: spectrum
            anchors.top: spectrumTitle.bottom
            anchors.topMargin: Theme.unit
            width: parent.width
            height: root.spectrumHeight

            property real barWidth: width / root.bands

            // One bar per band. Each is a full-height color ramp (lime → orange → red),
            // cut to the band's level: cheap, because only the cut height changes.
            Repeater
            {
                model: root.bands
                delegate: Item
                {
                    required property int index
                    x: index * spectrum.barWidth + 1
                    width: spectrum.barWidth - 2
                    height: spectrum.height * Math.min(1, (root.levels[index] ?? 0) / 100)
                    anchors.bottom: parent.bottom
                    clip: true

                    Behavior on height { NumberAnimation { duration: 60 } }

                    Rectangle
                    {
                        anchors.bottom: parent.bottom
                        width: parent.width
                        height: spectrum.height
                        gradient: Gradient
                        {
                            GradientStop { position: 0.0; color: Theme.warn }
                            GradientStop { position: 0.35; color: Theme.active }
                            GradientStop { position: 1.0; color: Theme.ok }
                        }
                    }
                }
            }

            // Dark lines across all bars: turns them into HUD segments. Drawn once, never changes.
            Repeater
            {
                model: Math.floor(spectrum.height / 6)
                delegate: Rectangle
                {
                    required property int index
                    y: index * 6
                    width: spectrum.width
                    height: 2
                    color: Theme.bg
                }
            }

            // Floor line
            Rectangle
            {
                anchors.bottom: parent.bottom
                width: parent.width
                height: 1
                color: Theme.line
            }
        }
    }
}
