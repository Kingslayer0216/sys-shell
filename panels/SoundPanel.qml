import QtQuick
import Quickshell
import Quickshell.Services.Pipewire
import qs.components
import qs

PopupWindow
{
    implicitWidth: 260
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

    // Short names for the current output's audio
    property var audio: Pipewire.defaultAudioSink?.audio
    property real vol: audio?.volume ?? 0
    property color volColor: audio?.muted ? Theme.dim
                           : vol > 0.9 ? Theme.warn
                           : vol > 0.6 ? Theme.active
                           : Theme.info

    PwObjectTracker { objects: [Pipewire.defaultAudioSink] }

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Column
    {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        // --- Header: title + percentage ---
        Item
        {
            width: parent.width
            height: title.height

            Text
            {
                id: title
                text: Labels.title("AUDIO", "volume")
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                anchors.right: parent.right
                text: audio?.muted ? "MUTED" : String(Math.round(vol * 100)).padStart(3, "0") + "%"
                color: volColor
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        // --- Volume slider ---
        HudSlider
        {
            width: parent.width
            value: Math.min(vol, 1)
            color: volColor
            onMoved: (v) => { if (audio) audio.volume = v }
        }

        Row
        {
            spacing: Theme.unit

            CutButton
            {
                text: "MUTE"
                selected: audio?.muted ?? false
                accent: Theme.warn                  // red when muted
                onClicked: if (audio) audio.muted = !audio.muted
            }

            KanjiLabel
            {
                text: Labels.get(audio?.muted ? "mute" : "output")
                color: audio?.muted ? Theme.warn : Theme.kanji
                anchors.verticalCenter: parent.verticalCenter
            }
        }
        // --- Output devices ---
        Text
        {
            text: Labels.title("OUTPUT", "output")
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        Repeater
        {
            model: Pipewire.nodes.values.filter(n =>
                n.isSink && !n.isStream && n.audio
                && !/hdmi|displayport/i.test(n.name + " " + (n.description ?? "")))

            delegate: Text
            {
                required property var modelData
                property bool current: modelData === Pipewire.defaultAudioSink

                width: parent.width
                text: (current ? "▶ " : "  ") + (modelData.nickname || modelData.description || modelData.name)
                color: current ? Theme.info : Theme.text
                elide: Text.ElideRight
                font.family: Theme.font
                font.pixelSize: Theme.fontSize

                TapHandler { onTapped: Pipewire.preferredDefaultAudioSink = modelData }
                HoverHandler { cursorShape: Qt.PointingHandCursor }
            }
        }
    }
}