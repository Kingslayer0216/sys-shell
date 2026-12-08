import QtQuick
import qs

// HUD-style slider: track, colored fill, thin handle. value is 0–1.
Item
{
    id: root
    property real value: 0
    property color color: Theme.info
    signal moved(real value)            // fires while clicking or dragging

    implicitHeight: Theme.unit * 2

    // Track
    Rectangle
    {
        id: track
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        height: 4
        color: Theme.line
    }

    // Fill
    Rectangle
    {
        anchors.left: track.left
        anchors.verticalCenter: track.verticalCenter
        width: track.width * root.value
        height: 4
        color: root.color
    }

    // Handle
    Rectangle
    {
        width: 4
        height: Theme.unit * 2
        x: (root.width - width) * root.value
        anchors.verticalCenter: parent.verticalCenter
        color: Theme.text
    }

    // A MouseArea (not a TapHandler): we need the mouse position while dragging
    MouseArea
    {
        anchors.fill: parent
        cursorShape: Qt.PointingHandCursor
        function setFrom(x) { root.moved(Math.max(0, Math.min(1, x / width))) }
        onPressed: (mouse) => setFrom(mouse.x)
        onPositionChanged: (mouse) => { if (pressed) setFrom(mouse.x) }
    }
}