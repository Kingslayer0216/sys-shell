import QtQuick
import qs

// Battery as segments ▮▮▮▯ that empty one by one
Row
{
    id: root
    property real value: 0              // 0–100
    property int segments: 4            // how many blocks
    property color color: Theme.ok
    property int segmentWidth: 3
    property int segmentHeight: 10
    spacing: 1

    Repeater
    {
        model: root.segments
        delegate: Rectangle
        {
            required property int index
            width: root.segmentWidth
            height: root.segmentHeight
            // 4 segments = 25% each: segment 0 lit above 0%, segment 1 above 25%...
            color: root.value > index * (100 / root.segments) ? root.color : Theme.line

            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }
}
