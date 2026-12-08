import QtQuick
import Quickshell
import qs.components
import qs.panels
import qs

// The full bar on the main monitor:
// [workspaces]──[battery]──────[ target ]──────[comms]──[status + clock]
PanelWindow
{
    id: bar
    property bool monitorOpen: false
    property bool soundOpen: false
    property bool commsOpen: false
    property bool powerOpen: false

    anchors
    {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"


    SystemClock
    {
        id: clock
        precision: SystemClock.Seconds
    }

        // --- Left module: workspaces ---
    WorkspaceModule
    {
        id: leftPanel
        barScreen: bar.screen
        anchors.left: parent.left
        anchors.leftMargin: Theme.unit
        anchors.verticalCenter: parent.verticalCenter
    }

        // --- Battery island (left side: it grows with every device) ---
    CutPanel
    {
        id: islandPanel
        anchors.fill: island
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    BatteryIsland
    {
        id: island
        anchors.left: leftPanel.right
        anchors.leftMargin: Theme.unit * 5      // 4 units gap + 1 for the island's own box padding
        anchors.verticalCenter: parent.verticalCenter

        onClicked: bar.powerOpen = !bar.powerOpen
    }

        // --- Middle module: target ---
        // The free space between the battery island and comms.
    // The middle module centers itself here instead of on the screen,
    // so it can never run into its neighbours.
    Item
    {
        id: middleSpace
        anchors.left: islandPanel.right
        anchors.right: commsPanel.left
        anchors.top: parent.top
        anchors.bottom: parent.bottom
    }

    CutPanel
    {
        id: centerPanel
        visible: target.visible
        anchors.fill: target
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Target
    {
        id: target
        anchors.centerIn: middleSpace
        maxWidth: middleSpace.width - Theme.unit * 8      // breathing room on both sides
        visible: maxWidth > 120                           // too little room: hide instead of overlap
    }

        // --- Right module: readouts + clock ---
    CutPanel
    {
        id: rightPanel
        anchors.left: status.left
        anchors.right: clockText.right
        anchors.top: clockText.top
        anchors.bottom: clockText.bottom
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Text
    {
        id: clockText
        color: Theme.info
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
        anchors.right: parent.right
        anchors.rightMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter
        text:
        {
            if (clock.date.getSeconds() % 2 === 0)
            {
                return Qt.formatDateTime(clock.date, "yyyy-MM-dd hh mm")
            }
            else
            {
                return Qt.formatDateTime(clock.date, "yyyy-MM-dd hh:mm")
            }
        }
    }

    KanjiLabel
    {
        id: clockLabel
        text: "時刻"
        anchors.right: clockText.left
        anchors.rightMargin: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter
    }

    Status
    {
        id: status
        anchors.right: clockLabel.left
        anchors.rightMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter
        onStatusClicked: bar.monitorOpen = !bar.monitorOpen
        onVolClicked: bar.soundOpen = !bar.soundOpen
    }

        // --- Comms module: network + bluetooth ---
    CutPanel
    {
        id: commsPanel
        anchors.fill: comms
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Comms
    {
        id: comms
        anchors.right: rightPanel.left
        anchors.rightMargin: Theme.unit * 4
        anchors.verticalCenter: parent.verticalCenter
        onClicked: bar.commsOpen = !bar.commsOpen
    }

        // --- MONITOR popup ---
    MonitorPanel
    {
        anchor.window: bar
        anchor.rect.x: rightPanel.x + rightPanel.width - implicitWidth
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.monitorOpen
    }

        // --- SOUND popup ---
    SoundPanel
    {
        anchor.window: bar
        anchor.rect.x: rightPanel.x
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.soundOpen
    }

        // --- COMMS popup ---
    CommsPanel
    {
        anchor.window: bar
        anchor.rect.x: commsPanel.x
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.commsOpen
    }

        // --- POWER popup (follows the island) ---
    PowerPanel
    {
        anchor.window: bar
        anchor.rect.x: islandPanel.x
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.powerOpen
    }

    // --- Connecting lines ---
    Rectangle   // left → island
    {
        anchors.left: leftPanel.right
        anchors.right: islandPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }

    Rectangle   // island → middle
    {
        anchors.left: islandPanel.right
        anchors.right: centerPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }

    Rectangle   // middle → comms
    {
        anchors.left: centerPanel.right
        anchors.right: commsPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }

    Rectangle   // comms → right
    {
        anchors.left: commsPanel.right
        anchors.right: rightPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }
}
