import QtQuick
import Quickshell
import qs

Row
{
    id: root
    spacing: Theme.unit * 2
    signal clicked()

    TapHandler { onTapped: root.clicked() }
    HoverHandler { cursorShape: Qt.PointingHandCursor }

    Network
    {
        compact: Config.hasTelemetryScreen
        anchors.verticalCenter: parent.verticalCenter
    }
}
