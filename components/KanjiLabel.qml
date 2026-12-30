import QtQuick
import qs

// Small Japanese label. Use it like a Text, with a key from Labels.qml:
// KanjiLabel { text: Labels.get("power"); anchors.verticalCenter: parent.verticalCenter }
// Hides itself when empty (labelStyle "off"), so it takes no room.
Text
{
    visible: text !== ""
    color: Theme.kanji
    font.family: Theme.fontJp
    font.pixelSize: Theme.fontSize - 2
    anchors.verticalCenterOffset: Theme.kanjiOffset
}
