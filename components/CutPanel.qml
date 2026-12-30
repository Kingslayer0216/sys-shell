import qs
import QtQuick
import Quickshell
import QtQuick.Shapes

Shape
{
    id: root
    width: 40
    height: 20
    property color fill: Theme.active
    property color stroke: root.activeFocus ? Theme.info : Theme.line      // cyan frame = where Tab is
    property int cut: 5

    ShapePath
    {
        fillColor: root.fill
        strokeColor: root.stroke
        strokeWidth: 1
        startX: root.cut; startY: 0        // start: top, after the cut
        PathLine { x: root.width; y: 0 }    // top-right corner
        PathLine { x: root.width; y: root.height - root.cut }   // down the right side
        PathLine { x: root.width - root.cut; y: root.height }   // diagonal cut, bottom-right
        PathLine { x: 0; y: root.height }    // bottom-left corner
        PathLine { x: 0; y: root.cut }     // up the left side
        PathLine { x: root.cut; y: 0 }     // diagonal cut, back to start
    }
}