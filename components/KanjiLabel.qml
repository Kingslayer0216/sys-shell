import QtQuick
import qs

// Small Japanese label (作業, 時刻, 電源...). Use it like a Text:
// KanjiLabel { text: "電源"; anchors.verticalCenter: parent.verticalCenter }
Text
{
    color: Theme.kanji
    font.family: Theme.fontJp
    font.pixelSize: Theme.fontSize - 2
    anchors.verticalCenterOffset: Theme.kanjiOffset
}
