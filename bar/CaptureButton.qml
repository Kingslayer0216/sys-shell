import QtQuick
import Quickshell
import qs.components
import qs.services
import qs

// Camera button for any bar.
//   left click  = the capture bar, on this screen
//   right click = instant snip of the main screen (where games run), no editor
//   while recording: blinking ● REC 00:42, click to stop
Row
{
    spacing: Theme.unit / 2

    KanjiLabel { text: Labels.get("capture"); anchors.verticalCenter: parent.verticalCenter }
    Text
    {
        text: Capture.recording ? "● REC " + Capture.recordTime() : "\uf030"     // \uf030 = camera icon
        color: Capture.recording ? Theme.warn : captureHover.hovered ? Theme.active : Theme.text
        font.family: Capture.recording ? Theme.font : Theme.fontIcon
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter

        SequentialAnimation on opacity       // REC blinks
        {
            running: Capture.recording
            loops: Animation.Infinite
            NumberAnimation { to: 0.3; duration: 600 }
            NumberAnimation { to: 1.0; duration: 600 }
        }
    }

    TapHandler
    {
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        onTapped: (eventPoint, button) =>
        {
            if (Capture.recording)
                Capture.stop()
            else if (button === Qt.RightButton)
                Capture.quickSnip()
            else
            {
                // QsWindow.window = the bar this button sits in, so the capture bar opens on its screen
                Capture.barScreen = QsWindow.window?.screen ?? null
                Capture.barOpen = !Capture.barOpen
            }
        }
    }
    HoverHandler { id: captureHover; cursorShape: Qt.PointingHandCursor }
}
