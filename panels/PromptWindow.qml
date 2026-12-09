import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.components
import qs.services
import qs

// Shows Prompt.ask / askNumber / confirm / info: a dark overlay with a box in the middle.
// While open it takes the WHOLE keyboard (exclusive focus), which is why
// typing lives here and not inside the popup panels.
//
// Keys: Enter = OK / YES, Escape = CANCEL / NO. Clicking outside the box = cancel.
PanelWindow
{
    id: root
    visible: Prompt.open
    property bool reveal: false         // SHOW button: show the password letters

    readonly property bool typing: Prompt.mode === "text" || Prompt.mode === "number"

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

    // Every time it opens: empty field, letters hidden, keyboard to the right place
    onVisibleChanged:
    {
        if (!visible) return
        input.text = ""
        reveal = false
        if (typing) input.forceActiveFocus()
        else keyCatcher.forceActiveFocus()
    }

    // Click outside the box = cancel
    MouseArea
    {
        anchors.fill: parent
        onClicked: Prompt.cancel()
    }

    // Catches Enter / Escape when there's no text field (confirm / info)
    Item
    {
        id: keyCatcher
        Keys.onReturnPressed: Prompt.mode === "confirm" ? Prompt.accept("") : Prompt.cancel()
        Keys.onEnterPressed: Prompt.mode === "confirm" ? Prompt.accept("") : Prompt.cancel()
        Keys.onEscapePressed: Prompt.cancel()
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
            wrapMode: Text.WordWrap
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
        }

        // --- Big number (confirm / info): "123 456" ---
        Text
        {
            visible: Prompt.value !== ""
            width: parent.width
            horizontalAlignment: Text.AlignHCenter
            text: Prompt.value
            color: Theme.info
            font.family: Theme.font
            font.pixelSize: Theme.fontSize * 3
            font.letterSpacing: 4
        }

        // --- The input field (text / number) ---
        Item
        {
            visible: root.typing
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
                font.letterSpacing: Prompt.mode === "number" ? 4 : 0
                echoMode: Prompt.secret && !root.reveal ? TextInput.Password : TextInput.Normal
                passwordCharacter: "*"

                // Numbers only, max 6 digits, in number mode
                validator: RegularExpressionValidator
                {
                    regularExpression: Prompt.mode === "number" ? /[0-9]{0,6}/ : /.*/
                }

                Keys.onReturnPressed: Prompt.accept(text)
                Keys.onEnterPressed: Prompt.accept(text)       // the Enter on the number pad
                Keys.onEscapePressed: Prompt.cancel()
            }
        }

        // --- Buttons, depending on the kind of question ---
        Row
        {
            spacing: Theme.unit

            // text / number: CANCEL  [SHOW]  OK
            CutButton { visible: root.typing; text: "CANCEL"; onClicked: Prompt.cancel() }
            CutButton
            {
                visible: root.typing && Prompt.secret
                text: root.reveal ? "HIDE" : "SHOW"
                selected: root.reveal
                accent: Theme.info
                selectedText: Theme.bg
                onClicked: { root.reveal = !root.reveal; input.forceActiveFocus() }
            }
            CutButton { visible: root.typing; text: "OK"; selected: true; onClicked: Prompt.accept(input.text) }

            // confirm: NO  YES
            CutButton
            {
                visible: Prompt.mode === "confirm"
                text: "NO"
                selected: true
                accent: Theme.warn
                selectedText: Theme.bg
                onClicked: Prompt.cancel()
            }
            CutButton
            {
                visible: Prompt.mode === "confirm"
                text: "YES"
                selected: true
                accent: Theme.ok
                selectedText: Theme.bg
                onClicked: Prompt.accept("")
            }

            // info: CLOSE
            CutButton { visible: Prompt.mode === "info"; text: "CLOSE"; onClicked: Prompt.cancel() }
        }

        Text
        {
            text: Prompt.mode === "confirm" ? "ENTER = YES   ESC = NO"
                : Prompt.mode === "info"    ? "ESC = CLOSE"
                :                             "ENTER = OK   ESC = CANCEL"
            color: Theme.dim
            font.family: Theme.font
            font.pixelSize: Theme.fontSize - 2
        }
    }
}
