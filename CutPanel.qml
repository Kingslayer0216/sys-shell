import QtQuick
import Quickshell
import QtQuick.Shapes

Shape  
        {
            width:40
            height: 20
            anchors.centerIn: parent
            ShapePath 
            {
                fillColor: Theme.active
                strokeColor: Theme.line
                strokeWidth: 1
                startX: 5; startY: 0        // start: top, after the cut
                PathLine { x: 40; y: 0 }    // top-right corner
                PathLine { x: 40; y: 15 }   // down the right side  
                PathLine { x: 35; y: 20 }   // diagonal cut, bottom-right
                PathLine { x: 0; y: 20 }    // bottom-left corner
                PathLine { x: 0; y: 5 }     // up the left side
                PathLine { x: 5; y: 0 }     // diagonal cut, back to start
            }
        }