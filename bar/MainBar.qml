import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services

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
    readonly property bool powerMenuOpen: Session.open && Session.screen === bar.screen
    property bool calendarOpen: false
    property bool powerOpen: false
    property bool dashboardOpen: false
    anchors
    {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
        // Keyboard only while the calendar is open (for typing events)
    WlrLayershell.keyboardFocus: calendarOpen ? WlrKeyboardFocus.OnDemand : WlrKeyboardFocus.None
    color: "transparent"


    SystemClock
    {
        id: clock
        precision: SystemClock.Seconds
    }

            // --- Power button (far left) ---
    CutPanel
    {
        id: powerPanel
        anchors.fill: powerButton
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: bar.powerMenuOpen ? Theme.warn : Theme.line
    }

    Row
    {
        id: powerButton
        anchors.left: parent.left
        anchors.leftMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter
        spacing: Theme.unit / 2

        Text
        {
            text: "⏻"
            color: powerHover.hovered || bar.powerMenuOpen ? Theme.warn : Theme.text
            font.family: Theme.fontIcon
            font.pixelSize: Theme.fontSize + 2
            anchors.verticalCenter: parent.verticalCenter
        }
        KanjiLabel { text: Labels.get("shutdown"); anchors.verticalCenter: parent.verticalCenter }

        TapHandler { onTapped: Session.toggle(bar.screen) }
        HoverHandler { id: powerHover; cursorShape: Qt.PointingHandCursor }
    }

        // --- Left module: workspaces ---
    WorkspaceModule
    {
        id: leftPanel
        barScreen: bar.screen
        anchors.left: powerPanel.right
        anchors.leftMargin: Theme.unit * 4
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
        anchors.leftMargin: Theme.unit * 5      // 4 gap + 1 for the island's box padding
        anchors.verticalCenter: parent.verticalCenter

        onClicked: bar.powerOpen = !bar.powerOpen
    }

        // --- Middle module: target ---
    // Centered in the free space between island and comms, so it never overlaps them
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
        maxWidth: middleSpace.width - Theme.unit * 8
        visible: maxWidth > 120                           // too little room: hide
        onClicked: bar.dashboardOpen = !bar.dashboardOpen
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

        TapHandler
        {
            onTapped:
            {
                bar.calendarOpen = !bar.calendarOpen
                bar.monitorOpen = false
            }
        }
        HoverHandler { cursorShape: Qt.PointingHandCursor }
    }

    CalendarPanel
    {
        anchor.window: bar
        anchor.rect.x: rightPanel.x + rightPanel.width - implicitWidth
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.calendarOpen
    }

    KanjiLabel
    {
        id: clockLabel
        text: Labels.get("clock")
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
        onStatusClicked:
        {
            bar.monitorOpen = !bar.monitorOpen
            bar.calendarOpen = false
        }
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
            // --- DASHBOARD popup (centered under the target) ---
    Dashboard
    {
        anchor.window: bar
        anchor.rect.x: centerPanel.x + centerPanel.width / 2 - implicitWidth / 2
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.dashboardOpen
        onSettingsRequested: { bar.dashboardOpen = false; Settings.toggle(bar.screen) }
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
            // --- POWER MENU popup (under the ⏻ button) ---
    PowerMenu
    {
        anchor.window: bar
        anchor.rect.x: powerPanel.x
        anchor.rect.y: bar.height + Theme.unit
        visible: bar.powerMenuOpen
        onDone: Session.close()
    }

    Rectangle   // power → workspaces
    {
        anchors.left: powerPanel.right
        anchors.right: leftPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }
}
