import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.components
import qs.services
import qs

// SETTINGS // 設定: one window for everything that's set per machine.
// Opened with SUPER + comma (keybinds.lua sends quickshell:settings). Escape or click outside closes.
// Tabs: LOOK, DISPLAYS, MONITORS (brightness), NIGHT (night mode + day cycle), GAMES (VRR profiles); more later (dashboard tabs, keybinds...).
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
                text: "NIGHT"
                selected: root.tab === "night"
                onClicked: root.tab = "night"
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

        // --- NIGHT: night mode like f.lux (services/NightLight.qml) ---
        Column
        {
            id: nightTab
            visible: root.tab === "night"
            width: parent.width
            spacing: Theme.unit

            // Never leave the screens stuck on a preview
            onVisibleChanged: if (!visible) NightLight.stopPreview()

            // --- Header: mode, pause, and what the screen is at now ---
            Item
            {
                width: parent.width
                height: Theme.unit * 4

                Column
                {
                    anchors.verticalCenter: parent.verticalCenter
                    Text
                    {
                        text: "NIGHT MODE  // ALL SCREENS"
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                    }
                    // NOW: BEDTIME · 60 % · 4200 K
                    Text
                    {
                        text: NightLight.previewHour >= 0
                            ? "PREVIEW " + NightLight.clock(NightLight.previewHour) + "  ·  " + NightLight.previewLevel.gamma
                              + " %  ·  " + NightLight.previewLevel.temp + " K" + (NightLight.playing ? "  // CLICK TO STOP EARLY" : "")
                            : NightLight.paused ? "PAUSED UNTIL " + NightLight.clock(new Date(NightLight.pausedUntil).getHours()
                                  + new Date(NightLight.pausedUntil).getMinutes() / 60)
                            : "NOW: " + NightLight.current.phase.toUpperCase()
                              + "  ·  " + NightLight.current.gamma + " %  ·  " + NightLight.current.temp + " K"
                        color: NightLight.previewHour >= 0 ? Theme.info : NightLight.paused ? Theme.warn : Theme.active
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                    }
                }

                Row
                {
                    anchors.right: parent.right
                    anchors.verticalCenter: parent.verticalCenter
                    spacing: Theme.unit / 2

                    CutButton
                    {
                        text: NightLight.paused ? "RESUME" : "PAUSE 1H"
                        accent: Theme.warn
                        selected: NightLight.paused
                        onClicked: NightLight.paused ? NightLight.resume() : NightLight.pause(1)
                    }

                    // OFF / ON (holds the BEDTIME level) / AUTO (follows sun and bedtime)
                    Repeater
                    {
                        model: ["off", "on", "auto"]
                        delegate: CutButton
                        {
                            required property string modelData
                            text: modelData.toUpperCase()
                            selected: modelData === "auto" ? Settings.nightAuto
                                : !Settings.nightAuto && Settings.nightMode === (modelData === "on")
                            onClicked:
                            {
                                Settings.nightAuto = modelData === "auto"
                                if (modelData !== "auto") Settings.nightMode = modelData === "on"
                            }
                        }
                    }
                }
            }

            // --- The day cycle: brightness and warmth over 24 hours ---
            Item
            {
                width: parent.width
                height: Theme.unit * 18

                CutPanel
                {
                    anchors.fill: parent
                    fill: Theme.panel
                    stroke: Theme.line
                }

                Canvas
                {
                    id: dayGraph
                    anchors.fill: parent
                    anchors.margins: Theme.unit * 1.5

                    // The day's curve is worked out only when a setting changes (289 points with
                    // sun math is too much for every frame); the ball just redraws on top
                    property var points: []
                    property var curveDeps: [Settings.nightAuto, Settings.nightMode, Settings.nightStyle,
                                             Settings.nightDim, Settings.nightTemp, Settings.nightSunsetDim,
                                             Settings.nightSunsetTemp, Settings.nightFade, Settings.nightWake,
                                             Settings.nightBedHours, Settings.nightLat, Settings.nightLon]
                    onCurveDepsChanged:
                    {
                        points = []         // recalculated on the next paint
                        requestPaint()
                    }
                    property var ballDeps: [NightLight.current, NightLight.previewHour]
                    onBallDepsChanged: requestPaint()
                    onVisibleChanged: if (visible) requestPaint()

                    // The "now" line moves, so once a minute
                    Timer
                    {
                        interval: 60000
                        running: dayGraph.visible
                        repeat: true
                        onTriggered:
                        {
                            dayGraph.points = []     // the sun moves a little every day
                            dayGraph.requestPaint()
                        }
                    }

                    onPaint:
                    {
                        const ctx = getContext("2d")
                        const w = width, h = height - 14          // 14 px at the bottom for the hours
                        ctx.reset()
                        ctx.font = "10px '" + Theme.font + "'"
                        const xOf = hour => hour / 24 * w
                        const style = Settings.nightStyle

                        // Grid: a line every 3 hours, with the time under it
                        ctx.strokeStyle = Theme.line
                        ctx.fillStyle = Theme.dim
                        ctx.lineWidth = 1
                        for (let hour = 0; hour <= 24; hour += 3)
                        {
                            const x = Math.round(xOf(hour)) + 0.5
                            ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, h); ctx.stroke()
                            if (hour < 24) ctx.fillText(String(hour).padStart(2, "0"), x + 2, h + 11)
                        }

                        // The level every 5 minutes, from the same math that drives the screen
                        // (only when the cache was cleared by a setting change)
                        if (points.length === 0)
                        {
                            let list = []
                            for (let i = 0; i <= 288; i++)
                                list.push(NightLight.levelAt(NightLight.today(i / 12)))
                            points = list
                        }

                        // What the screen looks like at a level: white, warmed by the
                        // color temperature, darkened by the gamma. Kelvin → RGB is the
                        // usual approximation (Tanner Helland), scaled so 6500 K = white.
                        function kelvin(k)
                        {
                            const t = k / 100
                            const c = x => Math.max(0, Math.min(255, x))
                            const r = t <= 66 ? 255 : c(329.698727446 * Math.pow(t - 60, -0.1332047592))
                            const g = t <= 66 ? c(99.4708025861 * Math.log(t) - 161.1195681661)
                                              : c(288.1221695283 * Math.pow(t - 60, -0.0755148492))
                            const b = t >= 66 ? 255 : t <= 19 ? 0 : c(138.5177312231 * Math.log(t - 10) - 305.0447927307)
                            return [r, g, b]
                        }
                        const white = kelvin(6500)
                        function colorOf(p, alpha)
                        {
                            const rgb = kelvin(p.temp)
                            const ch = i => Math.round(Math.min(255, rgb[i] / white[i] * 255) * p.gamma / 100)
                            return "rgba(" + ch(0) + "," + ch(1) + "," + ch(2) + "," + alpha + ")"
                        }

                        // The curve the area and the ball sit on: brightness, or warmth for WARM
                        const mainOf = style === "warm" ? (p => (p.temp - 2500) / 4000) : (p => (p.gamma - 30) / 70)
                        const yOf = p => (1 - mainOf(p)) * h

                        // --- The effect: the area under the curve, colored like the screen will be ---
                        const grad = ctx.createLinearGradient(0, 0, w, 0)
                        for (let i = 0; i < points.length; i += 6)          // a stop every 30 minutes
                            grad.addColorStop(i / (points.length - 1), colorOf(points[i], 0.45))
                        ctx.fillStyle = grad
                        ctx.beginPath()
                        ctx.moveTo(0, h)
                        for (let i = 0; i < points.length; i++)
                            ctx.lineTo(xOf(i / 12), yOf(points[i]))
                        ctx.lineTo(w, h)
                        ctx.closePath()
                        ctx.fill()

                        // A curve: 1 = normal (top), 0 = the slider's minimum (bottom)
                        function curve(color, valueOf)
                        {
                            ctx.strokeStyle = color
                            ctx.lineWidth = 2
                            ctx.beginPath()
                            for (let i = 0; i < points.length; i++)
                            {
                                const x = xOf(i / 12)
                                const y = (1 - valueOf(points[i])) * h
                                if (i === 0) ctx.moveTo(x, y)
                                else ctx.lineTo(x, y)
                            }
                            ctx.stroke()
                        }
                        if (style !== "warm") curve(Theme.text, p => (p.gamma - 30) / 70)     // 30–100 %
                        if (style !== "dim") curve("#ff8a3d", p => (p.temp - 2500) / 4000)    // 2500–6500 K

                        // A labelled marker line
                        function marker(hour, label, color, y)
                        {
                            ctx.fillStyle = color
                            ctx.fillRect(Math.round(xOf(hour)), 0, 1, h)
                            ctx.fillText(label + " " + NightLight.clock(hour), xOf(hour) + 4, y)
                        }

                        if (Settings.nightAuto)
                        {
                            const sun = NightLight.hasLocation
                                ? NightLight.sunTimes(new Date(), Settings.nightLat, Settings.nightLon) : null
                            if (sun && sun.polar === "")
                            {
                                marker(sun.rise, "SUNRISE", Theme.info, 10)
                                marker(sun.set, "SUNSET", Theme.info, 10)
                            }
                            marker(NightLight.bedHour, "BED", "#9d7bff", 22)
                            marker(NightLight.wakeHour, "WAKE", "#9d7bff", 22)
                        }

                        // Now: the line. The ball sits at now, or at the preview time,
                        // filled with the screen's color there
                        const now = new Date()
                        const nowHour = now.getHours() + now.getMinutes() / 60
                        const previewing = NightLight.previewHour >= 0
                        const ballHour = previewing ? NightLight.previewHour : nowHour
                        const ballX = xOf(ballHour)
                        const cur = previewing ? NightLight.levelAt(NightLight.today(ballHour)) : NightLight.current
                        const ballY = yOf(cur)

                        ctx.fillStyle = Theme.active
                        ctx.fillRect(Math.round(xOf(nowHour)) - 1, 0, 2, h)
                        if (previewing)
                        {
                            ctx.fillStyle = Theme.info
                            ctx.fillRect(Math.round(ballX), 0, 1, h)
                        }

                        ctx.beginPath()
                        ctx.arc(ballX, ballY, 7, 0, 2 * Math.PI)
                        ctx.fillStyle = colorOf(cur, 1)
                        ctx.fill()
                        ctx.lineWidth = 2
                        ctx.strokeStyle = previewing ? Theme.info : Theme.active
                        ctx.stroke()

                        // "NOW 60 % · 4200 K" (or the preview's time), on whichever side has room
                        const label = (previewing ? NightLight.clock(ballHour) : "NOW") + " "
                            + (style !== "warm" ? cur.gamma + " %" : "")
                            + (style === "both" ? " · " : "") + (style !== "dim" ? cur.temp + " K" : "")
                        const labelW = ctx.measureText(label).width
                        const labelX = ballX + 12 + labelW < w ? ballX + 12 : ballX - 12 - labelW
                        const labelY = Math.max(10, Math.min(h - 4, ballY + 4))
                        ctx.fillStyle = previewing ? Theme.info : Theme.active
                        ctx.fillText(label, labelX, labelY)
                    }

                    // Drag: preview that time of day on the screens, back to now on release.
                    // Click: play once round the day, from now back to now; click again to stop early.
                    MouseArea
                    {
                        anchors.fill: parent
                        cursorShape: Qt.PointingHandCursor
                        property real startX: 0
                        property bool dragged: false

                        onPressed: mouse =>
                        {
                            startX = mouse.x
                            dragged = false
                        }
                        onPositionChanged: mouse =>
                        {
                            if (!pressed) return
                            if (Math.abs(mouse.x - startX) > 4) dragged = true
                            if (!dragged) return
                            NightLight.playing = false
                            NightLight.previewHour = Math.max(0, Math.min(23.99, mouse.x / width * 24))
                        }
                        onReleased:
                        {
                            if (dragged) NightLight.stopPreview()
                            else if (NightLight.playing) NightLight.stopPreview()
                            else NightLight.play()
                        }
                    }
                }
            }

            Text
            {
                text: (Settings.nightStyle !== "warm" ? "━ BRIGHTNESS   " : "")
                    + (Settings.nightStyle !== "dim" ? "━ WARMTH   " : "")
                    + (Settings.nightAuto ? "" : "// ON/OFF BY HAND: FLAT LINE")
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 1
            }

            // --- Profiles: presets, your saved ones, and saving the current setup ---
            Flow
            {
                width: parent.width
                spacing: Theme.unit / 2

                Repeater
                {
                    model: NightLight.presets
                    delegate: CutButton
                    {
                        required property var modelData
                        text: modelData.name
                        selected: NightLight.matches(modelData)
                        accent: Theme.info
                        selectedText: Theme.bg
                        onClicked: NightLight.load(modelData)
                    }
                }

                // Saved profiles: click to load, ✕ to delete
                Repeater
                {
                    model: Settings.nightProfiles
                    delegate: Row
                    {
                        required property var modelData
                        spacing: 0
                        CutButton
                        {
                            text: modelData.name
                            selected: NightLight.matches(modelData)
                            onClicked: NightLight.load(modelData)
                        }
                        CutButton
                        {
                            text: "✕"
                            accent: Theme.warn
                            onClicked: NightLight.deleteProfile(modelData.name)
                        }
                    }
                }
            }

            Row
            {
                spacing: Theme.unit / 2

                Rectangle
                {
                    width: Theme.unit * 20
                    height: saveButton.height
                    color: Theme.bg
                    border.color: profileName.activeFocus ? Theme.active : Theme.line
                    border.width: 1

                    TextInput
                    {
                        id: profileName
                        anchors.fill: parent
                        anchors.margins: Theme.unit / 2
                        verticalAlignment: TextInput.AlignVCenter
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 1
                        maximumLength: 16
                        onAccepted: saveButton.clicked()

                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            visible: profileName.text === "" && !profileName.activeFocus
                            text: "PROFILE NAME"
                            color: Theme.dim
                            font: profileName.font
                        }
                    }
                }
                CutButton
                {
                    id: saveButton
                    text: "SAVE CURRENT"
                    onClicked:
                    {
                        NightLight.saveProfile(profileName.text)
                        profileName.text = ""
                    }
                }
            }

            // --- The filter and the two levels ---
            Row
            {
                spacing: Theme.unit / 2
                Text
                {
                    anchors.verticalCenter: parent.verticalCenter
                    width: Theme.unit * 10
                    text: "FILTER"
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                }
                Repeater
                {
                    model: ["warm", "dim", "both"]
                    delegate: CutButton
                    {
                        required property string modelData
                        text: modelData.toUpperCase()
                        selected: Settings.nightStyle === modelData
                        onClicked: Settings.nightStyle = modelData
                    }
                }
            }

            // One card per level, each with the sliders its filter uses
            Repeater
            {
                model: [
                    { title: "SUNSET  // FROM SUNSET TO BEDTIME", dim: "nightSunsetDim", temp: "nightSunsetTemp" },
                    { title: "BEDTIME  // AND WHEN SWITCHED ON", dim: "nightDim", temp: "nightTemp" }
                ]
                delegate: Item
                {
                    id: level
                    required property var modelData
                    width: parent.width
                    height: levelColumn.height + Theme.unit * 3

                    CutPanel
                    {
                        anchors.fill: parent
                        fill: Theme.panel
                        stroke: Theme.line
                    }

                    Column
                    {
                        id: levelColumn
                        anchors.left: parent.left
                        anchors.right: parent.right
                        anchors.top: parent.top
                        anchors.margins: Theme.unit * 1.5
                        spacing: Theme.unit

                        Text
                        {
                            text: level.modelData.title
                            color: Theme.text
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }

                        Repeater
                        {
                            model: [
                                { prop: level.modelData.dim, part: "dim", label: "BRIGHTNESS", min: 30, max: 100,
                                  step: 5, unit: " %", from: "#1a1d24", to: "#d8dee9" },
                                { prop: level.modelData.temp, part: "warm", label: "WARMTH", min: 2500, max: 6500,
                                  step: 100, unit: " K", from: "#ff8a3d", to: "#cfe6ff" }
                            ]
                            delegate: Item
                            {
                                id: slider
                                required property var modelData
                                property int value: Settings[modelData.prop]
                                property real amount: (value - modelData.min) / (modelData.max - modelData.min)

                                visible: Settings.nightStyle === "both" || Settings.nightStyle === modelData.part
                                width: parent.width
                                height: Theme.unit * 2

                                function set(v)
                                {
                                    v = Math.round(v / modelData.step) * modelData.step
                                    Settings[modelData.prop] = Math.max(modelData.min, Math.min(modelData.max, v))
                                }

                                Text
                                {
                                    id: sliderLabel
                                    anchors.verticalCenter: parent.verticalCenter
                                    width: Theme.unit * 18
                                    text: slider.modelData.label + " " + slider.value + slider.modelData.unit
                                    color: Theme.active
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                }

                                Item
                                {
                                    anchors.left: sliderLabel.right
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
                                            GradientStop { position: 0; color: slider.modelData.from }
                                            GradientStop { position: 1; color: slider.modelData.to }
                                        }
                                    }
                                    Rectangle       // handle
                                    {
                                        anchors.verticalCenter: parent.verticalCenter
                                        x: parent.width * slider.amount - width / 2
                                        width: 4
                                        height: parent.height
                                        color: Theme.text
                                    }
                                    MouseArea
                                    {
                                        anchors.fill: parent
                                        function setFrom(x)
                                        {
                                            const m = slider.modelData
                                            slider.set(m.min + Math.max(0, Math.min(1, x / width)) * (m.max - m.min))
                                        }
                                        // While held, the preview layer shows the effect (smooth);
                                        // the real screen gets the value once, on release
                                        onPressed: mouse =>
                                        {
                                            NightLight.sliding = true
                                            setFrom(mouse.x)
                                        }
                                        onPositionChanged: mouse => { if (pressed) setFrom(mouse.x) }
                                        onReleased: NightLight.sliding = false
                                        onCanceled: NightLight.sliding = false
                                        onWheel: wheel => slider.set(slider.value
                                            + (wheel.angleDelta.y > 0 ? 1 : -1) * slider.modelData.step)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            // --- Schedule (AUTO): wake-up time, when bedtime starts, fade, location ---
            Item
            {
                visible: Settings.nightAuto
                width: parent.width
                height: scheduleColumn.height + Theme.unit * 3

                CutPanel
                {
                    anchors.fill: parent
                    fill: Theme.panel
                    stroke: Theme.line
                }

                Column
                {
                    id: scheduleColumn
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.unit * 1.5
                    spacing: Theme.unit

                    // WAKE [07:00]   BEDTIME 8H 9H 10H BEFORE → 22:00
                    Row
                    {
                        spacing: Theme.unit / 2
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "WAKE"
                            width: Theme.unit * 6
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                        Rectangle
                        {
                            width: Theme.unit * 9
                            height: Theme.unit * 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.bg
                            border.color: activeFocus || children[0].activeFocus ? Theme.active : Theme.line
                            border.width: 1

                            TextInput
                            {
                                anchors.fill: parent
                                anchors.margins: Theme.unit / 2
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                text: Settings.nightWake
                                validator: RegularExpressionValidator { regularExpression: /^\d{1,2}:\d{2}$/ }
                                // Saved when you press Enter or click elsewhere
                                onEditingFinished: Settings.nightWake = text
                            }
                        }
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "  BEDTIME"
                            width: Theme.unit * 10
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                        Repeater
                        {
                            model: [8, 9, 10]
                            delegate: CutButton
                            {
                                required property int modelData
                                text: modelData + "H"
                                selected: Settings.nightBedHours === modelData
                                onClicked: Settings.nightBedHours = modelData
                            }
                        }
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "  BEFORE → " + NightLight.clock(NightLight.bedHour)
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                    }

                    // FADE 30/60/90 MIN
                    Row
                    {
                        spacing: Theme.unit / 2
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "FADE"
                            width: Theme.unit * 6
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                        Repeater
                        {
                            model: [30, 60, 90]
                            delegate: CutButton
                            {
                                required property int modelData
                                text: modelData + " MIN"
                                selected: Settings.nightFade === modelData
                                onClicked: Settings.nightFade = modelData
                            }
                        }
                    }

                    // LAT [59.33]  LON [18.06]  DETECT  ·  sun status
                    Row
                    {
                        spacing: Theme.unit / 2
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: "LAT"
                            width: Theme.unit * 6
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                        Rectangle
                        {
                            width: Theme.unit * 9
                            height: Theme.unit * 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.bg
                            border.color: activeFocus || children[0].activeFocus ? Theme.active : Theme.line
                            border.width: 1

                            TextInput
                            {
                                anchors.fill: parent
                                anchors.margins: Theme.unit / 2
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                text: Settings.nightLat === 999 ? "" : String(Settings.nightLat)
                                validator: DoubleValidator { bottom: -90; top: 90 }
                                // Saved when you press Enter or click elsewhere
                                onEditingFinished: { const v = parseFloat(text); if (!isNaN(v)) Settings.nightLat = v }
                            }
                        }
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            text: " LON"
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                        }
                        Rectangle
                        {
                            width: Theme.unit * 9
                            height: Theme.unit * 3
                            anchors.verticalCenter: parent.verticalCenter
                            color: Theme.bg
                            border.color: activeFocus || children[0].activeFocus ? Theme.active : Theme.line
                            border.width: 1

                            TextInput
                            {
                                anchors.fill: parent
                                anchors.margins: Theme.unit / 2
                                verticalAlignment: TextInput.AlignVCenter
                                color: Theme.text
                                font.family: Theme.font
                                font.pixelSize: Theme.fontSize - 1
                                text: Settings.nightLon === 999 ? "" : String(Settings.nightLon)
                                validator: DoubleValidator { bottom: -180; top: 180 }
                                // Saved when you press Enter or click elsewhere
                                onEditingFinished: { const v = parseFloat(text); if (!isNaN(v)) Settings.nightLon = v }
                            }
                        }
                        CutButton
                        {
                            text: NightLight.locating ? "..." : "DETECT"
                            accent: Theme.info
                            onClicked: NightLight.locate()
                        }
                        Text
                        {
                            anchors.verticalCenter: parent.verticalCenter
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            text: !NightLight.hasLocation ? "  SET A LOCATION FOR SUNSET"
                                : NightLight.sun.polar === "night" ? "  POLAR NIGHT"
                                : NightLight.sun.polar === "day" ? "  MIDNIGHT SUN"
                                : "  SUN " + NightLight.clock(NightLight.sun.rise) + " – " + NightLight.clock(NightLight.sun.set)
                            color: NightLight.hasLocation ? Theme.info : Theme.warn
                        }
                    }

                    Text
                    {
                        width: parent.width
                        text: "DETECT asks ipinfo.io once, from your IP. Or type the numbers and press Enter."
                        wrapMode: Text.Wrap
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize - 2
                    }
                }
            }
        }
    }
}
