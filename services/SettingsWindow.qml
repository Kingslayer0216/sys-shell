import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.components
import qs.services
import qs

// SETTINGS // 設定: one window for everything that's set per machine.
// Opened with SUPER + comma (keybinds.lua sends quickshell:settings). Escape or click outside closes.
// Tabs: LOOK, DISPLAYS, MONITORS (brightness + night mode), GAMES (VRR profiles); more later (dashboard tabs, keybinds...).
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
            CutButton
            {
                text: "MONITORS"
                selected: root.tab === "monitors"
                onClicked: root.tab = "monitors"
            }
            CutButton
            {
                text: "GAMES"
                selected: root.tab === "games"
                onClicked: root.tab = "games"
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

        // --- MONITORS: brightness per screen over DDC/CI (services/Monitors.qml) ---
        Column
        {
            id: monitorsTab
            visible: root.tab === "monitors"
            width: parent.width
            spacing: Theme.unit

            // Scan each time the tab opens (monitors may have changed)
            onVisibleChanged: if (visible) Monitors.scan()

            Item
            {
                width: parent.width
                height: rescanButton.height

                Text
                {
                    anchors.verticalCenter: parent.verticalCenter
                    text: !Monitors.available ? "DDCUTIL NOT INSTALLED // sudo pacman -S ddcutil"
                        : Monitors.scanning ? "SCANNING MONITORS..."
                        : "Drag or scroll to set brightness. Needs i2c-dev loaded."
                    color: Monitors.available ? Theme.dim : Theme.warn
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }
                CutButton
                {
                    id: rescanButton
                    anchors.right: parent.right
                    text: "RESCAN"
                    onClicked: Monitors.scan()
                }
            }

            // --- Night mode: every screen at once (hyprsunset) ---
            Item
            {
                id: nightCard
                width: parent.width
                height: nightColumn.height + Theme.unit * 3
                property bool warm: Settings.nightStyle === "warm" || Settings.nightStyle === "both"
                property bool dim: Settings.nightStyle === "dim" || Settings.nightStyle === "both"

                CutPanel
                {
                    anchors.fill: parent
                    fill: Theme.panel
                    stroke: Settings.nightMode ? Theme.active : Theme.line
                }

                Column
                {
                    id: nightColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.unit * 1.5
                    spacing: Theme.unit

                    // Title, style buttons, ON/OFF
                    Item
                    {
                        width: parent.width
                        height: nightToggle.height

                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "NIGHT MODE  // ALL SCREENS"
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                        Row
                        {
                            anchors.right: parent.right
                            spacing: Theme.unit / 2
                            Repeater
                            {
                                model: ["warm", "dim", "both"]
                                delegate: CutButton
                                {
                                    required property string modelData
                                    text: modelData.toUpperCase()
                                    selected: Settings.nightStyle === modelData
                                    accent: Theme.info
                                    selectedText: Theme.bg
                                    onClicked: Settings.nightStyle = modelData
                                }
                            }
                            CutButton
                            {
                                id: nightToggle
                                text: Settings.nightMode ? "ON" : "OFF"
                                selected: Settings.nightMode
                                onClicked: Settings.nightMode = !Settings.nightMode
                            }
                        }
                    }

                    // One slider per part of the style: WARMTH (2500–6500 K), BRIGHTNESS (30–100 %)
                    Repeater
                    {
                        model: [
                            { key: "warm", label: "WARMTH", min: 2500, max: 6500, step: 100, unit: " K",
                              from: "#ff8a3d", to: "#cfe6ff" },
                            { key: "dim", label: "BRIGHTNESS", min: 30, max: 100, step: 5, unit: " %",
                              from: "#1a1d24", to: "#d8dee9" }
                        ]
                        delegate: Item
                        {
                            id: nightRow
                            required property var modelData
                            property int value: modelData.key === "warm" ? Settings.nightTemp : Settings.nightDim
                            property real amount: (value - modelData.min) / (modelData.max - modelData.min)

                            visible: modelData.key === "warm" ? nightCard.warm : nightCard.dim
                            width: parent.width
                            height: Theme.unit * 2
                            opacity: Settings.nightMode ? 1 : 0.4

                            function set(v)
                            {
                                v = Math.round(v / modelData.step) * modelData.step
                                v = Math.max(modelData.min, Math.min(modelData.max, v))
                                if (modelData.key === "warm") Settings.nightTemp = v
                                else Settings.nightDim = v
                            }

                            Text
                            {
                                id: nightLabel
                                anchors.verticalCenter: parent.verticalCenter
                                width: Theme.unit * 18
                                text: nightRow.modelData.label + " " + nightRow.value + nightRow.modelData.unit
                                color: Settings.nightMode ? Theme.active : Theme.dim
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                            }

                            Item
                            {
                                anchors.left: nightLabel.right
                                anchors.right: parent.right
                                anchors.verticalCenter: parent.verticalCenter
                                height: parent.height

                                Rectangle       // track
                                {
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: parent.width
                                    height: 4
                                    gradient: Gradient
                                    {
                                        orientation: Gradient.Horizontal
                                        GradientStop { position: 0; color: nightRow.modelData.from }
                                        GradientStop { position: 1; color: nightRow.modelData.to }
                                    }
                                }
                                Rectangle       // handle
                                {
                                    anchors.verticalCenter: parent.verticalCenter
                                    x: parent.width * nightRow.amount - width / 2
                                    width: 4
                                    height: parent.height
                                    color: Theme.text
                                }
                                MouseArea
                                {
                                    anchors.fill: parent
                                    function setFrom(x)
                                    {
                                        const m = nightRow.modelData
                                        nightRow.set(m.min + Math.max(0, Math.min(1, x / width)) * (m.max - m.min))
                                    }
                                    onPressed: mouse => setFrom(mouse.x)
                                    onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
                                    onWheel: wheel => nightRow.set(nightRow.value
                                        + (wheel.angleDelta.y > 0 ? 1 : -1) * nightRow.modelData.step)
                                }
                            }
                        }
                    }
                }
            }

            Repeater
            {
                model: Config.sortedScreens()
                delegate: Item
                {
                    id: mon
                    required property var modelData
                    property string name: modelData.name
                    property bool ddc: Monitors.has(name)

                    width: parent.width
                    height: Theme.unit * 8

                    CutPanel
                    {
                        anchors.fill: parent
                        fill: Theme.panel
                        stroke: Theme.line
                    }

                    // DP-1 · Legion 34W-2c
                    Text
                    {
                        id: monName
                        anchors.left: parent.left
                        anchors.top: parent.top
                        anchors.margins: Theme.unit * 1.5
                        text: mon.name + "  " + (mon.modelData.model || "")
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    Text
                    {
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.unit * 1.5
                        text: mon.ddc ? "BRIGHTNESS " + Monitors.value(mon.name) + "%"
                            : Monitors.scanning ? "..." : "NO DDC"
                        color: mon.ddc ? Theme.active : Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }

                    // --- Slider ---
                    Item
                    {
                        id: slider
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.bottom: parent.bottom
                        anchors.margins: Theme.unit * 1.5
                        height: Theme.unit * 2
                        opacity: mon.ddc ? 1 : 0.3

                        Rectangle       // track
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width
                            height: 4
                            color: Theme.line
                        }
                        Rectangle       // filled part
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            width: parent.width * Monitors.value(mon.name) / Monitors.max(mon.name)
                            height: 4
                            color: Theme.active
                        }
                        Rectangle       // handle
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            x: parent.width * Monitors.value(mon.name) / Monitors.max(mon.name) - width / 2
                            width: 4
                            height: parent.height
                            color: Theme.text
                        }

                        MouseArea
                        {
                            anchors.fill: parent
                            enabled: mon.ddc
                            function setFrom(x)
                            {
                                Monitors.setBrightness(mon.name, x / width * Monitors.max(mon.name))
                            }
                            onPressed: mouse => setFrom(mouse.x)
                            onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
                            onWheel: wheel => Monitors.setBrightness(mon.name,
                                Monitors.value(mon.name) + (wheel.angleDelta.y > 0 ? 5 : -5))
                        }
                    }
                }
            }
        }

        // --- GAMES: which games get VRR, which run at a fixed refresh (services/Games.qml) ---
        Column
        {
            id: gamesTab
            visible: root.tab === "games"
            width: parent.width
            spacing: Theme.unit
            property bool picking: false        // the open-windows list is showing

            Text
            {
                width: parent.width
                text: "VRR flickers on some panels (VA, OLED), worst with HDR and big FPS swings. "
                    + "FIXED and HDR keep the refresh rate locked for that game. "
                    + "Games in gamescope all share the class 'gamescope'."
                wrapMode: Text.Wrap
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }

            // Add from the windows that are open right now (start the game first)
            CutButton
            {
                text: gamesTab.picking ? "DONE" : "+ ADD FROM OPEN WINDOWS"
                selected: gamesTab.picking
                onClicked:
                {
                    gamesTab.picking = !gamesTab.picking
                    if (gamesTab.picking) Games.scanWindows()
                }
            }

            Repeater
            {
                model: gamesTab.picking ? Games.windows : []
                delegate: Item
                {
                    required property var modelData
                    width: parent.width
                    height: addButton.height

                    Text
                    {
                        anchors.verticalCenter: parent.verticalCenter
                        width: parent.width - addButton.width - Theme.unit
                        elide: Text.ElideRight
                        text: modelData.cls + "  ·  " + modelData.title
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }
                    CutButton
                    {
                        id: addButton
                        anchors.right: parent.right
                        text: Settings.games.some(g => g.cls === modelData.cls) ? "ADDED" : "ADD"
                        onClicked: Games.add(modelData.cls, modelData.title)
                    }
                }
            }

            Text
            {
                visible: Settings.games.length === 0 && !gamesTab.picking
                text: "NO GAMES YET // START ONE, THEN ADD IT FROM OPEN WINDOWS"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
                font.letterSpacing: 1
            }

            // One card per game
            Repeater
            {
                model: Settings.games
                delegate: Item
                {
                    id: game
                    required property var modelData
                    property var profile: Games.profiles[modelData.profile] ?? Games.profiles.vrr

                    width: parent.width
                    height: gameInfo.height + Theme.unit * 3

                    CutPanel
                    {
                        anchors.fill: parent
                        fill: Theme.panel
                        stroke: game.profile.fixed ? Theme.active : Theme.line
                    }

                    Column
                    {
                        id: gameInfo
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.unit * 1.5
                        spacing: Theme.unit / 2

                        // Name · class, and REMOVE
                        Item
                        {
                            width: parent.width
                            height: removeButton.height
                            Text
                            {
                                anchors.verticalCenter: parent.verticalCenter
                                width: parent.width - removeButton.width - Theme.unit
                                elide: Text.ElideRight
                                text: game.modelData.name + "  ·  " + game.modelData.cls
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize
                            }
                            CutButton
                            {
                                id: removeButton
                                anchors.right: parent.right
                                text: "REMOVE"
                                accent: Theme.warn
                                onClicked: Games.remove(game.modelData.cls)
                            }
                        }

                        // Profile buttons
                        Row
                        {
                            spacing: Theme.unit / 2
                            Repeater
                            {
                                model: Games.profileOrder
                                delegate: CutButton
                                {
                                    required property string modelData
                                    text: Games.profiles[modelData].name
                                    selected: game.modelData.profile === modelData
                                    onClicked: Games.setProfile(game.modelData.cls, modelData)
                                }
                            }
                        }

                        // What this profile means / how to set the game up
                        Text
                        {
                            width: parent.width
                            text: game.profile.hint
                            wrapMode: Text.Wrap
                            color: game.profile.fixed ? Theme.active : Theme.info
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }
                }
            }
        }
    }
}
