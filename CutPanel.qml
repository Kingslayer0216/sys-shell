import QtQuick
import Quickshell
import QtQuick.Shapes

Shape  
{   
    id: root
    width:40
    height: 20
    ShapePath 
    {
        fillColor: Theme.active
        strokeColor: Theme.line
        strokeWidth: 1
        startX: 5; startY: 0        // start: top, after the cut
        PathLine { x:root.width; y: 0 }    // top-right corner
        PathLine { x: root.width; y: root.height - 5 }   // down the right side
        PathLine { x: root.width - 5; y: root.height }   // diagonal cut, bottom-right
        PathLine { x: 0; y: root.height }    // bottom-left corner
        PathLine { x: 0; y: 5 }     // up the left side
        PathLine { x: 5; y: 0 }     // diagonal cut, back to start
    }
}