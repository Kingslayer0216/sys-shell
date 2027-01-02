import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.components
import qs.services
import qs

// SETTINGS // 設定: one window for everything that's set per machine.
// Opened with SUPER + comma (keybinds.lua sends quickshell:settings). Escape or click outside closes.
// Tabs: LOOK, DISPLAYS; more later (dashboard tabs, keybinds...).
// Open state lives in Settings (services/Settings.qml), so the dashboard can open it too.
PanelWindow
{
    id: root
    property string tab: "look"
    visible: Settings.open

    // Whole screen, on top, takes the keyboard (same recipe as the launcher)
    anchors
    {
        top: true
        bottom: true
        left: true
        right: true
    }
    screen: Settings.screen ?? Config.mainScreen     // the dashboard's monitor, else main
    exclusionMode: ExclusionMode.Ignore
    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
    WlrLayershell.namespace: "sys-shell-settings"
    color: Qt.rgba(0, 0, 0, 0.55)

    GlobalShortcut
    {
        name: "settings"
        description: "Open the settings"
        onPressed: Settings.toggle()
    }

    // Click outside the box closes
    MouseArea
    {
        anchors.fill: parent
        onClicked: Settings.open = false
    }

    // --- The box ---
    CutPanel
    {
        id: box
        anchors.centerIn: parent
        width: Theme.unit * 90
        height: content.height + Theme.unit * 4
        fill: Theme.bg
        stroke: Theme.active
        cut: 12

        // Clicks inside the box don't close it
        MouseArea { anchors.fill: parent }
    }

    Column
    {
        id: content
        anchors.centerIn: box
        width: box.width - Theme.unit * 4
        spacing: Theme.unit * 1.5

        focus: true
        Keys.onEscapePressed: Settings.open = false

        // --- Header ---
        Item
        {
            width: parent.width
            height: closeButton.height

            Text
            {
                text: Labels.title("SETTINGS", "settings")
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
                anchors.verticalCenter: parent.verticalCenter
            }
            CutButton
            {
                id: closeButton
                anchors.right: parent.right
                text: "CLOSE"
                onClicked: Settings.open = false
            }
        }

        // --- Tabs (more come later) ---
        Row
        {
            spacing: Theme.unit / 2
            CutButton
            {
                text: "LOOK"
                selected: root.tab === "look"
                onClicked: root.tab = "look"
            }
            CutButton
            {
                text: "DISPLAYS"
                selected: root.tab === "displays"
                onClicked: root.tab = "displays"
            }
        }

        // --- LOOK: how the shell shows things ---
        Column
        {
            visible: root.tab === "look"
            width: parent.width
            spacing: Theme.unit

            Text
            {
                text: "JAPANESE LABELS"
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                width: parent.width
                text: "MIX uses katakana for short words and kanji for the rest. OFF hides them."
                wrapMode: Text.Wrap
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }

            // One button per style; clicking saves to settings.json by itself
            Row
            {
                spacing: Theme.unit / 2
                Repeater
                {
                    model: ["kanji", "katakana", "mix", "off"]
                    delegate: CutButton
                    {
                        required property string modelData
                        text: modelData.toUpperCase()
                        selected: Settings.labelStyle === modelData
                        onClicked: Settings.labelStyle = modelData
                    }
                }
            }

            // Preview: updates as soon as a button is clicked
            Text
            {
                text: "PREVIEW  " + Labels.title("DASHBOARD", "dashboard") + "   " + Labels.title("SETTINGS", "settings")
                color: Theme.info
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        // --- DISPLAYS: every screen, and which bar it gets ---
        Column
        {
            visible: root.tab === "displays"
            width: parent.width
            spacing: Theme.unit

            Text
            {
                width: parent.width
                text: "AUTO picks by shape: the biggest screen is MAIN, a portrait one TELEMETRY, the rest MEDIA. "
                    + "Pin a screen to keep its bar no matter which port or position it's on."
                wrapMode: Text.Wrap
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }

            Repeater
            {
                model: Config.sortedScreens()
                delegate: Item
                {
                    id: row
                    required property var modelData
                    property var screen: modelData
                    property string role: Config.screenRole(screen)
                    property bool fixed: Config.isFixed(screen)

                    width: parent.width
                    height: info.height + Theme.unit * 3

                    CutPanel
                    {
                        anchors.fill: parent
                        fill: Theme.panel
                        stroke: row.fixed ? Theme.active : Theme.line
                    }

                    Column
                    {
                        id: info
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.unit * 1.5
                        spacing: Theme.unit / 2

                        // DP-1 · Legion 34W-2c · 3440×1440 · PORTRAIT
                        Row
                        {
                            spacing: Theme.unit
                            Text
                            {
                                text: row.screen.name
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize + 2
                            }
                            Text
                            {
                                text: (row.screen.model || "UNKNOWN MODEL") + " · "
                                    + row.screen.width + "×" + row.screen.height
                                    + (row.screen.height > row.screen.width ? " · PORTRAIT" : "")
                                color: Theme.dim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                                anchors.verticalCenter: parent.verticalCenter
                            }
                        }
                        Text
                        {
                            text: "ID " + Config.screenKey(row.screen)
                                + (row.fixed ? " // PINNED" : " // AUTO")
                                + " → " + row.role.toUpperCase()
                            color: row.fixed ? Theme.active : Theme.info
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }

                        // Role buttons
                        Row
                        {
                            spacing: Theme.unit / 2
                            CutButton
                            {
                                text: "AUTO"
                                selected: !row.fixed
                                accent: Theme.info
                                selectedText: Theme.bg
                                onClicked: Config.setRole(row.screen, "auto")
                            }
                            CutButton
                            {
                                text: "MAIN"
                                selected: row.fixed && row.role === "main"
                                onClicked: Config.setRole(row.screen, "main")
                            }
                            CutButton
                            {
                                text: "TELEMETRY"
                                selected: row.fixed && row.role === "telemetry"
                                onClicked: Config.setRole(row.screen, "telemetry")
                            }
                            CutButton
                            {
                                text: "MEDIA"
                                selected: row.fixed && row.role === "media"
                                onClicked: Config.setRole(row.screen, "media")
                            }
                        }
                    }
                }
            }
        }
    }
}
