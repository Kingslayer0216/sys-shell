import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs

// COMMS panel: connect / disconnect in three tabs (BT, 2.4G, WIFI). Batteries: POWER panel.
PopupWindow
{
    id: root

    property var adapter: Bluetooth.defaultAdapter
    property int tab: 0         // 0 = BT, 1 = 2.4G, 2 = WIFI
        onVisibleChanged:
    {
        if (visible) DeviceStats.refresh()
        else if (adapter) adapter.discovering = false      // stop scanning when closed
    }
    implicitWidth: 420
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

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
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit

        Text
        {
            text: Labels.title("COMMS", "net")
            color: Theme.active
            font.family: Theme.font
            font.pixelSize: Theme.fontSize
            font.letterSpacing: 2
        }

            // --- Tabs ---
        Row
        {
            spacing: Theme.unit
            CutButton { text: "BT";   selected: root.tab === 0; onClicked: root.tab = 0 }
            CutButton { text: "2.4G"; selected: root.tab === 1; onClicked: root.tab = 1 }
            CutButton { text: "WIFI"; visible: NetworkStats.hasWifi; selected: root.tab === 2; onClicked: root.tab = 2 }
        }

            // --- BT tab ---
        Column
        {
            visible: root.tab === 0
            width: parent.width
            spacing: Theme.unit

            Row
            {
                spacing: Theme.unit
                CutButton
                {
                    text: root.adapter?.enabled ? "ON" : "OFF"
                    selected: root.adapter?.enabled ?? false
                    onClicked: if (root.adapter) root.adapter.enabled = !root.adapter.enabled
                }
                KanjiLabel
                {
                    text: Labels.get("wireless")
                    color: root.adapter?.enabled ? Theme.kanji : Theme.line
                    anchors.verticalCenter: parent.verticalCenter
                }
                CutButton
                {
                    id: scanButton
                    visible: root.adapter?.enabled ?? false      // only when BT is on
                    text: root.adapter?.discovering ? "SCANNING" : "SCAN"
                    selectedText: Theme.bg
                    selected: root.adapter?.discovering ?? false
                    accent: Theme.info                           // cyan while scanning
                    onClicked: if (root.adapter) root.adapter.discovering = !root.adapter.discovering
                    SequentialAnimation on opacity
                    {
                        running: root.adapter?.discovering ?? false
                        loops: Animation.Infinite
                        NumberAnimation { to: 0.5; duration: 500 }
                        NumberAnimation { to: 1.0; duration: 500 }
                        onStopped: scanButton.opacity = 1
                    }
                }
            }

            Text
            {
                visible: btRepeater.count === 0
                text: "NO PAIRED DEVICES"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            Repeater
            {
                id: btRepeater
                model: Bluetooth.devices.values.filter(d => d.paired)

                delegate: Row
                {
                    required property var modelData
                    property int battery: Math.round(modelData.battery * 100)
                    property bool busy: modelData.state === BluetoothDeviceState.Connecting
                        || modelData.state === BluetoothDeviceState.Disconnecting

                    property color levelColor: Theme.batteryColor(battery)
                    spacing: Theme.unit

                    HoverHandler { id: rowHover }

                    // Name: click to link / unlink
                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: (modelData.connected ? "▶ " : "  ") + modelData.name.toUpperCase()
                        color: modelData.connected ? Theme.info : Theme.text
                        scrolling: rowHover.hovered
                        anchors.verticalCenter: parent.verticalCenter

                        TapHandler
                        {
                            onTapped:
                            {
                                if (busy) return
                                modelData.connected ? modelData.disconnect() : modelData.connect()
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }

                    Text
                    {
                        id: statusText
                        text:
                        {
                            if (modelData.state === BluetoothDeviceState.Connecting) return "LINKING…"
                            if (modelData.state === BluetoothDeviceState.Disconnecting) return "UNLINKING…"
                            const v = DeviceStats.btVersions[modelData.address]
                            if (v === "LE") return "BLE"
                            const codec = DeviceStats.codecFor(modelData.address)
                            return (v ? "BT " + v : "BT") + (codec ? " " + codec : "")
                        }
                        color: busy ? Theme.active : Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter

                        // Pulse while linking
                        SequentialAnimation on opacity
                        {
                            running: busy
                            loops: Animation.Infinite
                            NumberAnimation { to: 0.3; duration: 400 }
                            NumberAnimation { to: 1.0; duration: 400 }
                            onStopped: statusText.opacity = 1
                        }
                    }

                    RingGauge
                    {
                        visible: modelData.connected && modelData.batteryAvailable
                        value: parent.battery
                        color: parent.levelColor
                    }

                    // Red FORGET while hovering (asks first)
                    CutButton
                    {
                        visible: rowHover.hovered && !busy
                        text: "FORGET"
                        selected: true
                        accent: Theme.warn
                        selectedText: Theme.bg
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked:
                        {
                            const device = modelData
                            Prompt.confirm(Labels.title("BLUETOOTH", "delete"),
                                           "FORGET " + device.name.toUpperCase() + "? IT WILL HAVE TO PAIR AGAIN.", "",
                                           () => device.forget())
                        }
                    }
                }
            }
                        // --- New devices found while scanning ---
            KanjiLabel
            {
                visible: root.adapter?.discovering ?? false
                text: Labels.title("FOUND", "found")
                color: Theme.dim
            }

            // Without the agent, PIN / number pairing can't work
            Text
            {
                visible: (root.adapter?.discovering ?? false) && !BtAgent.ready
                width: parent.width
                wrapMode: Text.WordWrap
                text: "PIN PAIRING OFF: " + (BtAgent.error || "AGENT NOT RUNNING")
                color: Theme.warn
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 2
            }

            Repeater
            {
                // Named devices only: scanning also finds nameless BLE junk
                model: Bluetooth.devices.values.filter(d => !d.paired && d.deviceName)

                delegate: Row
                {
                    required property var modelData
                    spacing: Theme.unit

                    // Trust (reconnects by itself later), then pair. BtAgent asks if needed.
                    TapHandler
                    {
                        onTapped:
                        {
                            if (modelData.pairing) return
                            modelData.trusted = true
                            modelData.pair()
                        }
                    }
                    HoverHandler { id: foundHover; cursorShape: Qt.PointingHandCursor }

                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: "+ " + modelData.name.toUpperCase()
                        color: Theme.text
                        scrolling: foundHover.hovered
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text
                    {
                        text: modelData.pairing ? "PAIRING…" : "PAIR"
                        color: modelData.pairing ? Theme.active : Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }

            Text
            {
                visible: btRepeater.count > 0
                text: "CLICK NAME = LINK / UNLINK   HOVER = FORGET"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
        }

            // --- 2.4G tab ---
        Column
        {
            visible: root.tab === 1
            width: parent.width
            spacing: Theme.unit

            Text
            {
                visible: dongleRepeater.count === 0
                text: "NO DEVICES"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            Repeater
            {
                id: dongleRepeater
                model: DeviceStats.devices.filter(d => d.source !== "bluetooth" && d.source !== "upower")

                delegate: Row
                {
                    required property var modelData
                    property color levelColor: Theme.batteryColor(modelData.battery)
                    spacing: Theme.unit

                    Text
                    {
                        text: "▶ " + modelData.name.toUpperCase()
                        width: Theme.unit * 14
                        elide: Text.ElideRight
                        color: Theme.info
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text
                    {
                        text: "2.4G"
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    RingGauge
                    {
                        value: modelData.battery
                        color: parent.levelColor
                    }
                    Text
                    {
                        visible: modelData.charging
                        text: "⚡"
                        color: Theme.ok
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }

            // --- WIFI tab ---
        Column
        {
            visible: root.tab === 2
            width: parent.width
            spacing: Theme.unit

            // On / off
            Row
            {
                spacing: Theme.unit
                CutButton
                {
                    text: Wifi.enabled ? "ON" : "OFF"
                    selected: Wifi.enabled
                    onClicked: Wifi.setEnabled(!Wifi.enabled)
                }
                KanjiLabel
                {
                    text: Labels.get("wifi")
                    color: Wifi.enabled ? Theme.kanji : Theme.line
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Scan only while this tab is open
            Timer
            {
                interval: 10000
                running: root.visible && root.tab === 2
                repeat: true
                triggeredOnStart: true
                onTriggered: Wifi.scan()
            }

            Text
            {
                visible: Wifi.enabled && wifiRepeater.count === 0
                text: "SCANNING…"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            // NAME  [2.4G] [5G] [LOCK]  ▮▮▮▯  🔒 (needs a password)  [FORGET]
            Repeater
            {
                id: wifiRepeater
                model: Wifi.enabled ? Wifi.networks : []

                delegate: Row
                {
                    id: wifiRow
                    required property var modelData
                    property bool known: Wifi.saved.includes(modelData.ssid)
                    property bool needsPassword: modelData.secure && !known
                    property bool busy: Wifi.connecting === modelData.ssid
                    property bool locked: Wifi.isLocked(modelData.ssid)
                    property bool connected: Wifi.isOn(modelData)
                    spacing: Theme.unit

                    // The name is copied now: the list may re-scan while you type
                    function askPassword()
                    {
                        const ssid = modelData.ssid
                        Prompt.ask(Labels.title("WIFI", "password"), "PASSWORD FOR " + ssid.toUpperCase(), true,
                                   (password) => Wifi.connectWithPassword(ssid, password))
                    }

                    HoverHandler { id: wifiHover }

                    // Name: click to connect / disconnect
                    ScrollText
                    {
                        width: Theme.unit * 11
                        text: (wifiRow.connected ? "▶ " : "  ") + modelData.ssid.toUpperCase()
                        color: wifiRow.connected ? Theme.info
                             : Wifi.failed === modelData.ssid ? Theme.warn
                             : Theme.text
                        scrolling: wifiHover.hovered
                        anchors.verticalCenter: parent.verticalCenter

                        TapHandler
                        {
                            onTapped:
                            {
                                if (wifiRow.connected) { Wifi.disconnect(modelData.ssid); return }
                                if (wifiRow.needsPassword) wifiRow.askPassword()
                                else Wifi.connect(modelData.ssid, "")
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }

                    // LINKING… replaces the buttons while connecting
                    Text
                    {
                        visible: wifiRow.busy
                        text: "LINKING…"
                        color: Theme.active
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Band buttons: lit = the band you're on, dim = band not available
                    CutButton
                    {
                        visible: !wifiRow.busy
                        text: "2.4G"
                        enabled: modelData.bands.includes("2.4G")
                        opacity: enabled ? 1 : 0.25
                        selected: wifiRow.connected && modelData.band === "2.4G"
                        onClicked: wifiRow.needsPassword ? wifiRow.askPassword() : Wifi.connect(modelData.ssid, "2.4G")
                    }
                    CutButton
                    {
                        visible: !wifiRow.busy
                        text: "5G"
                        enabled: modelData.bands.includes("5G")
                        opacity: enabled ? 1 : 0.25
                        selected: wifiRow.connected && modelData.band === "5G"
                        onClicked: wifiRow.needsPassword ? wifiRow.askPassword() : Wifi.connect(modelData.ssid, "5G")
                    }

                    // Cyan LOCK = unlocked, red LOCKED = locked, faded = not the current network,
                    // invisible = not saved (keeps its space so the rows line up)
                    CutButton
                    {
                        visible: !wifiRow.busy
                        text: wifiRow.locked ? "LOCKED" : "LOCK"
                        width: Theme.unit * 8                   // LOCK and LOCKED line up
                        enabled: wifiRow.known && (wifiRow.locked || wifiRow.connected)
                        opacity: !wifiRow.known ? 0 : (enabled ? 1 : 0.25)
                        selected: true
                        accent: wifiRow.locked ? Theme.warn : Theme.info
                        selectedText: Theme.bg
                        onClicked: wifiRow.locked ? Wifi.unlock(modelData.ssid) : Wifi.toggleLock(modelData.ssid)
                    }

                    SegmentBar
                    {
                        value: modelData.signal
                        color: modelData.signal >= 60 ? Theme.ok
                             : modelData.signal >= 35 ? Theme.active
                             : Theme.warn
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Needs a password
                    Text
                    {
                        visible: wifiRow.needsPassword
                        text: "\u{F033E}"
                        color: Theme.active
                        font.family: Theme.fontIcon
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Red FORGET on saved networks while hovering (asks first)
                    CutButton
                    {
                        visible: wifiHover.hovered && wifiRow.known && !wifiRow.busy
                        text: "FORGET"
                        selected: true
                        accent: Theme.warn
                        selectedText: Theme.bg
                        anchors.verticalCenter: parent.verticalCenter
                        onClicked:
                        {
                            const ssid = modelData.ssid
                            Prompt.confirm(Labels.title("WIFI", "delete"),
                                           "FORGET " + ssid.toUpperCase() + "? THE SAVED PASSWORD IS DELETED.", "",
                                           () => Wifi.forget(ssid))
                        }
                    }
                }
            }

            Text
            {
                visible: wifiRepeater.count > 0
                text: "CLICK NAME = CONNECT / DISCONNECT   HOVER = FORGET"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize - 3
            }
        }
    }
}
