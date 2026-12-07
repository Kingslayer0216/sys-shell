import QtQuick
import qs

Item
{
    id: root
    property string text: ""
    property bool selected: Theme.text
    property color accent: Theme.active          // fill when selected
    property color selectedText: Theme.text      // text when selectedproperty bool selected: false
    signal clicked()

    implicitWidth: label.implicitWidth + Theme.unit * 2
    implicitHeight: Theme.unit * 2.5

   CutPanel
    {
        anchors.fill: parent
        fill: root.selected ? root.accent : Theme.panel
        stroke: Theme.line
    }

    Text
    {
        id: label
        anchors.centerIn: parent
        text: root.text
        color: root.selected ? root.selectedText : Theme.text
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
    
    TapHandler { onTapped: root.clicked() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }

}