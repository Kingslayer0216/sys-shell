import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs

// The capture bar: a small strip at the top of the main screen.
//   CAPTURE // 撮影  [SNIP][RECORD]  [REGION][WINDOW][SCREEN][ALL]  [EDIT] or [PC AUDIO][MIC]  [GO]
// Tab / Shift+Tab move between buttons, Enter or Space presses one, Escape closes.
PanelWindow
{
    id: root
    screen: Capture.barScreen ?? Config.mainScreen     // opens on the screen you clicked
    visible: Capture.barOpen

    anchors.top: true                   // only the top: the bar sits centered under the main bar
    margins.top: Theme.barHeight + Theme.unit * 2
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive     // so Tab and Escape work
    WlrLayershell.namespace: "sys-shell-capture"
    color: "transparent"

    implicitWidth: content.width + Theme.unit * 4
    implicitHeight: content.height + Theme.unit * 3

    // On open: keyboard on the first button
    onVisibleChanged: if (visible) snipButton.forceActiveFocus()

    property var targets: [
        { id: "region", name: "REGION" },
        { id: "window", name: "WINDOW" },
        { id: "screen", name: "SCREEN" },
        { id: "all",    name: "ALL" }
    ]

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Capture.mode === "record" ? Theme.warn : Theme.active
        cut: 10
    }

    Row
    {
        id: content
        anchors.centerIn: parent
        spacing: Theme.unit

        // Escape on any button bubbles up to here
        Keys.onEscapePressed: Capture.barOpen = false

        Text
        {
            text: Labels.title("CAPTURE", "capture")
            color: Capture.mode === "record" ? Theme.warn : Theme.active
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
            anchors.verticalCenter: parent.verticalCenter
        }

        Rectangle { width: 1; height: Theme.unit * 2.5; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }

        // --- Mode ---
        CutButton
        {
            id: snipButton
            text: "SNIP"
            selected: Capture.mode === "snip"
            onClicked: Capture.mode = "snip"
        }
        CutButton
        {
            text: "RECORD"
            selected: Capture.mode === "record"
            accent: Theme.warn
            onClicked: Capture.mode = "record"
        }

        Rectangle { width: 1; height: Theme.unit * 2.5; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }

        // --- What to capture ---
        Repeater
        {
            model: root.targets
            delegate: CutButton
            {
                required property var modelData
                visible: !(Capture.mode === "record" && modelData.id === "all")
                text: modelData.name
                selected: Capture.target === modelData.id
                onClicked: Capture.target = modelData.id
            }
        }

        Rectangle { width: 1; height: Theme.unit * 2.5; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }

        // --- Options: EDIT for snips, PC AUDIO + MIC for recordings ---
        CutButton
        {
            visible: Capture.mode === "snip"
            text: "EDIT"
            selected: Capture.edit
            accent: Theme.info
            selectedText: Theme.bg
            onClicked: Capture.edit = !Capture.edit
        }
        CutButton
        {
            visible: Capture.mode === "record"
            text: "PC AUDIO"
            selected: Capture.pcAudio
            accent: Theme.info
            selectedText: Theme.bg
            onClicked: Capture.pcAudio = !Capture.pcAudio
        }
        CutButton
        {
            visible: Capture.mode === "record"
            text: "MIC"
            selected: Capture.mic
            accent: Theme.info
            selectedText: Theme.bg
            onClicked: Capture.mic = !Capture.mic
        }

        Rectangle { width: 1; height: Theme.unit * 2.5; color: Theme.line; anchors.verticalCenter: parent.verticalCenter }

        // --- Go ---
        CutButton
        {
            text: Capture.mode === "record" ? "● REC" : "▣ SNAP"
            selected: true
            accent: Capture.mode === "record" ? Theme.warn : Theme.active
            onClicked: Capture.go()
        }
    }
}
