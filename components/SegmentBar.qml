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
        model: root.segments            // a number as model = repeat that many times
        delegate: Rectangle
        {
            required property int index
            width: root.segmentWidth
            height: root.segmentHeight
            // Each segment covers an equal share: with 4 segments, 25% each.
            // Segment 0 is lit above 0%, segment 1 above 25%, and so on.
            color: root.value > index * (100 / root.segments) ? root.color : Theme.line

            Behavior on color { ColorAnimation { duration: 300 } }
        }
    }
}
