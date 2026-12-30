import QtQuick
import Quickshell
import qs.components
import qs.services
import qs

// Power menu: opens from the ⏻ button at the far left of the bar.
// Every action asks YES / NO in the Prompt window first, so a misclick can't shut the PC down.
PopupWindow
{
    id: root
    signal done()                       // tells MainBar to close the menu

    implicitWidth: content.width + Theme.unit * 4
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

    // name, kanji, the question asked, the command run on YES, and whether it's a "hard" one (red)
       property var actions: [
        { name: "LOCK",     kanji: Labels.get("lock"), hard: false, lock: true,
          question: "", command: [] },
        { name: "SUSPEND",  kanji: Labels.get("suspend"), hard: false, lock: true,
          question: "SUSPEND THE COMPUTER?",
          command: ["systemctl", "suspend"] },
        { name: "LOGOUT",   kanji: Labels.get("logout"), hard: false,
          question: "LOG OUT? OPEN APPS WILL CLOSE.",
          // hyprshutdown closes apps nicely; plain exit if it isn't installed
          command: ["sh", "-c", "command -v hyprshutdown >/dev/null && hyprshutdown || hyprctl dispatch 'hl.dsp.exit()'"] },
        { name: "REBOOT",   kanji: Labels.get("reboot"), hard: true,
          question: "RESTART THE COMPUTER?",
          command: ["systemctl", "reboot"] },
        { name: "SHUTDOWN", kanji: Labels.get("poweroff"), hard: true,
          question: "SHUT DOWN THE COMPUTER?",
          command: ["systemctl", "poweroff"] }
    ]

        function run(action)
    {
        root.done()

        // LOCK: no question, just lock
        if (action.command.length === 0)
        {
            Session.lock()
            return
        }

        Prompt.confirm(Labels.title("POWER", "shutdown"), action.question, "", () =>
        {
            if (action.lock)
            {
                // Lock first, then sleep 1 s later, so the lock is up before the screen goes dark
                Session.lock()
                Quickshell.execDetached(["sh", "-c", "sleep 1; " + action.command.join(" ")])
            }
            else
            {
                Quickshell.execDetached(action.command)
            }
        })
    }

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 10
    }

    Column
    {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Text
        {
            text: Labels.title("SYSTEM", "shutdown")
            color: Theme.warn
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
        }

        Repeater
        {
            model: root.actions
            delegate: Item
            {
                id: row
                required property var modelData
                width: Theme.unit * 24
                height: Theme.unit * 3.5

                CutPanel
                {
                    anchors.fill: parent
                    fill: rowHover.hovered ? (row.modelData.hard ? Theme.warn : Theme.active) : Theme.panel
                    stroke: Theme.line
                }
                Text
                {
                    text: row.modelData.name
                    color: Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }
                KanjiLabel
                {
                    text: row.modelData.kanji
                    color: rowHover.hovered ? Theme.text : Theme.kanji
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }

                HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                TapHandler { onTapped: root.run(row.modelData) }
            }
        }
    }
}
