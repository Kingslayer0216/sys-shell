import QtQuick
import qs

// A cut-corner button: tabs, ON/OFF toggles, ECO/BAL/PERF, MUTE...
Item
{
    id: root
    property string text: ""
    property bool selected: false
    property color accent: Theme.active          // fill when selected
    property color selectedText: Theme.text      // text when selected
    signal clicked()

    implicitWidth: label.implicitWidth + Theme.unit * 2
    implicitHeight: Theme.unit * 2.5
        // Keyboard: Tab moves here, Enter or Space presses it (in windows that take the keyboard)
    activeFocusOnTab: true
    Keys.onReturnPressed: root.clicked()
    Keys.onEnterPressed: root.clicked()
    Keys.onSpacePressed: root.clicked()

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
