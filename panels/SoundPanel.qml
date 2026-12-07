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

    // Short name for the current output's audio
    property var audio: Pipewire.defaultAudioSink?.audio
    property real vol: audio?.volume ?? 0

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
                text: "AUDIO // 音量"
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                anchors.right: parent.right
                text: audio?.muted ? "MUTED" : String(Math.round(vol * 100)).padStart(3, "0") + "%"
                color: audio?.muted ? Theme.dim
                : vol > 0.9 ? Theme.warn
                : vol > 0.6 ? Theme.active
                : Theme.info
                
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        // --- Volume slider ---
        Item
        {
            width: parent.width
            height: Theme.unit * 3

            Rectangle   // empty track
            {
                id: track
                anchors.left: parent.left
                anchors.right: parent.right
                anchors.verticalCenter: parent.verticalCenter
                height: 4
                color: Theme.panel
            }

            Rectangle   // filled part
            {
                anchors.left: track.left
                anchors.verticalCenter: track.verticalCenter
                height: 4
                width: track.width * Math.min(vol, 1)
                color: audio?.muted ? Theme.dim
                : vol > 0.9 ? Theme.warn
                : vol > 0.6 ? Theme.active
                : Theme.info
            }

            Rectangle   // handle
            {
                x: track.width * Math.min(vol, 1) - width / 2
                anchors.verticalCenter: track.verticalCenter
                width: 6
                height: 14
                color: Theme.text
            }

            MouseArea
            {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor

                function setFrom(x)
                {
                    const v = Math.max(0, Math.min(1, x / width))
                    if (audio) audio.volume = v
                }

                onPressed: (mouse) => setFrom(mouse.x)
                onPositionChanged: (mouse) => setFrom(mouse.x)
            }
        }
        Row
        {
            spacing: Theme.unit

            Item
            {
                width: Theme.unit * 8
                height: Theme.unit * 3

                CutPanel
                {
                    anchors.fill: parent
                    fill: audio?.muted ? Theme.warn : Theme.panel
                    stroke: Theme.line
                    cut: 5
                }

                Text
                {
                    anchors.centerIn: parent
                    text: "MUTE"
                    color: audio?.muted ? Theme.bg : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                MouseArea
                {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: if (audio) audio.muted = !audio.muted
                }
            }

            Text
            {
                text: audio?.muted ? "消音" : "出力"
                color: audio?.muted ? Theme.warn : Theme.kanji
                font.family: Theme.fontJp
                font.pixelSize: Theme.fontSize - 2
                anchors.verticalCenter: parent.verticalCenter
                anchors.verticalCenterOffset: Theme.kanjiOffset
            }
        }
        // --- Output devices ---
        Text
        {
            text: "OUTPUT // 出力"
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

                MouseArea
                {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: Pipewire.preferredDefaultAudioSink = modelData
                }
            }
        }
    }
}