import QtQuick
import qs

Item
{
    id: root
    property alias text: label.text
    property alias color: label.color
    property bool scrolling: false
    readonly property bool tooLong: label.implicitWidth > width

    implicitHeight: label.implicitHeight
    implicitWidth: label.implicitWidth
    clip: true      // hide the text that goes outside the box

    // When the hover ends, jump back to the start
    onScrollingChanged: if (!scrolling) label.x = 0

    Text
    {
        id: label
        width: root.scrolling ? implicitWidth : root.width
        elide: root.scrolling ? Text.ElideNone : Text.ElideRight
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.verticalCenter: parent.verticalCenter

        SequentialAnimation on x
        {
            running: root.scrolling && root.tooLong
            loops: Animation.Infinite
            PauseAnimation { duration: 600 }
            NumberAnimation
            {
                to: root.width - label.implicitWidth
                duration: Math.max(0, label.implicitWidth - root.width) * 30   // longer names scroll longer; never below 0
            }
            PauseAnimation { duration: 800 }
            NumberAnimation { to: 0; duration: 300 }
        }
    }
}