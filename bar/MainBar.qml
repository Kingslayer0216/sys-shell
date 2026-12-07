import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.components
import qs.panels
import qs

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

    Text
    {
        id: clockLabel
        text: "時刻"
        color: Theme.kanji
        font.family: Theme.fontJp
        font.pixelSize: Theme.fontSize - 2
        anchors.right: clockText.left
        anchors.rightMargin: Theme.unit / 2
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: Theme.kanjiOffset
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

        // --- Battery island ---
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
        anchors.right: commsPanel.left
        anchors.rightMargin: Theme.unit * 4
        anchors.verticalCenter: parent.verticalCenter
        
        onClicked: bar.powerOpen = !bar.powerOpen
    }

        // --- Middle module: target ---
    CutPanel
    {
        id: centerPanel
        anchors.fill: target
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Target
    {
        id: target
        anchors.centerIn: parent
    }

        // --- Left module: workspaces ---
    CutPanel
    {
        id: leftPanel
        anchors.fill: workspaceRow
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Rectangle
    {
        anchors.left: leftPanel.left
        anchors.bottom: leftPanel.bottom
        width: 40
        height: 2
        color: Theme.active
    }

    Row
    {
        id: workspaceRow
        spacing: Theme.unit
        anchors.left: parent.left
        anchors.leftMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter

        Text
        {
            text: "SYS//HYPR-01"
            color: Theme.active
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
            anchors.verticalCenter: parent.verticalCenter
        }

        Text
        {
            text: "作業"
            color: Theme.kanji
            font.family: Theme.fontJp
            font.pixelSize: Theme.fontSize - 2
            anchors.verticalCenter: parent.verticalCenter
            anchors.verticalCenterOffset: Theme.kanjiOffset
        }

        Repeater
        {
            model: Hyprland.workspaces
            delegate: WorkspaceButton {}
        }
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

        // --- POWER popup ---
    PowerPanel
    {
        anchor.window: bar
        anchor.rect.x: islandPanel.x
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.powerOpen
    }

    // --- Connecting lines ---
    Rectangle   // left → middle
    {
        anchors.left: leftPanel.right
        anchors.right: centerPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }

    Rectangle   // middle → island
{
    anchors.left: centerPanel.right
    anchors.right: islandPanel.left
    anchors.verticalCenter: parent.verticalCenter
    height: 1
    color: Theme.line
}

Rectangle   // island → comms
{
    anchors.left: islandPanel.right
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
