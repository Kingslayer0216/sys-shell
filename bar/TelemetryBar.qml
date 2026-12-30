import QtQuick
import Quickshell
import qs.components
import qs

PanelWindow
{
    id: telemetryBar
    anchors
    {
        top: true
        left: true
        right: true
    }
    implicitHeight: Theme.barHeight
    color: "transparent"

        // --- Left module: workspaces ---
    WorkspaceModule
    {
        id: workspaces
        barScreen: telemetryBar.screen
        anchors.left: parent.left
        anchors.leftMargin: Theme.unit
        anchors.verticalCenter: parent.verticalCenter
    }

        // --- Telemetry, right after the workspaces ---
    CutPanel
    {
        id: telemetryPanel
        anchors.fill: label
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    Telemetry
    {
        id: label
        anchors.left: workspaces.right
        anchors.leftMargin: Theme.unit * 5      // 4 units gap + 1 for the box's padding
        anchors.verticalCenter: parent.verticalCenter
        compact: telemetryBar.width < 1400
    }
    
        // --- Connecting line ---
    Rectangle   // workspaces → telemetry
    {
        anchors.left: workspaces.right
        anchors.right: telemetryPanel.left
        anchors.verticalCenter: parent.verticalCenter
        height: 1
        color: Theme.line
    }
            // --- Capture button (right edge) ---
    CutPanel
    {
        id: capturePanel
        anchors.fill: captureButton
        anchors.margins: -Theme.unit
        fill: Theme.bg
        stroke: Theme.line
    }

    CaptureButton
    {
        id: captureButton
        anchors.right: parent.right
        anchors.rightMargin: Theme.unit * 2
        anchors.verticalCenter: parent.verticalCenter
    }
}