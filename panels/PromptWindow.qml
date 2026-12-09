import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs

// Shows Prompt.ask(...): a dark overlay with a typing box in the middle.
// While open it takes the WHOLE keyboard (exclusive focus), which is why
// typing lives here and not inside the popup panels.
PanelWindow
{
    id: root
    visible: Prompt.open
    property bool reveal: false         // SHOW button: show the password letters

    // Cover the whole screen, on top of everything, without pushing windows away
    anchors
    {
        top: true
        bottom: true
        left: true
        right: true
    }
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "sys-shell-prompt"
    color: Qt.rgba(0, 0, 0, 0.55)        // dim everything behind the box

    // Every time it opens: empty field, letters hidden, cursor in the field
    onVisibleChanged:
    {
        if (!visible) return
        input.text = ""
        reveal = false
        input.forceActiveFocus()
    }

    // Click outside the box = cancel
    MouseArea
    {
        anchors.fill: parent
        onClicked: Prompt.close()
    }

    // --- The box ---
    CutPanel
    {
        id: box
        anchors.centerIn: parent
        width: 420
        height: content.height + Theme.unit * 4
        fill: Theme.bg
        stroke: Theme.active
        cut: 10

        // Clicks inside the box must NOT count as "outside"
        MouseArea { anchors.fill: parent }
    }

    Column
    {
        id: content
        anchors.centerIn: box
        width: box.width - Theme.unit * 4
        spacing: Theme.unit

        Text
        {
            text: Prompt.title
            color: Theme.active
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
        }

        Text
        {
            width: parent.width
            text: Prompt.label
            color: Theme.text
            elide: Text.ElideRight
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        // --- The input field ---
        Item
        {
            width: parent.width
            height: Theme.unit * 4

            CutPanel
            {
                anchors.fill: parent
                fill: Theme.panel
                stroke: input.activeFocus ? Theme.info : Theme.line
            }

            TextInput
            {
                id: input
                anchors.fill: parent
                anchors.leftMargin: Theme.unit
                anchors.rightMargin: Theme.unit
                verticalAlignment: TextInput.AlignVCenter
                clip: true
                color: Theme.text
                selectionColor: Theme.info
                selectedTextColor: Theme.bg
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
                echoMode: Prompt.secret && !root.reveal ? TextInput.Password : TextInput.Normal
                passwordCharacter: "*"

                Keys.onReturnPressed: Prompt.accept(text)
                Keys.onEnterPressed: Prompt.accept(text)       // the Enter on the number pad
                Keys.onEscapePressed: Prompt.close()
            }
        }

        // --- Buttons ---
        Row
        {
            spacing: Theme.unit
            CutButton { text: "CANCEL"; onClicked: Prompt.close() }
            CutButton
            {
                visible: Prompt.secret
                text: root.reveal ? "HIDE" : "SHOW"
                selected: root.reveal
                accent: Theme.info
                selectedText: Theme.bg
                onClicked: { root.reveal = !root.reveal; input.forceActiveFocus() }
            }
            CutButton { text: "OK"; selected: true; onClicked: Prompt.accept(input.text) }
        }

        Text
        {
            text: "ENTER = OK   ESC = CANCEL"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
        }
    }
}