import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs

// COMMS panel: connect / disconnect, in three tabs: BT, 2.4G dongles, WIFI.
// (Battery details live in the POWER panel.)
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
            text: "COMMS // 通信"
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
                    text: "無線"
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
                        onStopped: scanButton.opacity = 1     // back to full when it stops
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

                        // Pulse while linking, like the STATUS dot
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

                    // Red FORGET, shown while hovering the row. Asks first: it will have to pair again.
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
                            Prompt.confirm("BLUETOOTH // 削除",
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
                text: "FOUND // 発見"
                color: Theme.dim
            }

            // Without the agent, devices that need a PIN or a number check can't pair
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
                // Only devices with a real name: scanning also finds lots of nameless BLE junk
                model: Bluetooth.devices.values.filter(d => !d.paired && d.deviceName)

                delegate: Row
                {
                    required property var modelData
                    spacing: Theme.unit

                    // Click: trust it (so it can reconnect by itself later), then pair.
                    // If the device needs a PIN, a number check or a yes/no, BtAgent asks you.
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
                    text: "電波"
                    color: Wifi.enabled ? Theme.kanji : Theme.line
                    anchors.verticalCenter: parent.verticalCenter
                }
            }

            // Scan while this tab is open (every 10 s), not all the time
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

            // The network list. Each row:
            // NAME  [2.4G] [5G] [LOCK]  ▮▮▮▯  (🔒 = needs a password)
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
                    property bool connected: Wifi.isOn(modelData)      // really connected (not just trying)
                    spacing: Theme.unit

                    // New secured network: ask for the password, then connect with it.
                    // The name is copied right away: by the time you've typed the password,
                    // the list may have re-scanned and this row may show another network.
                    function askPassword()
                    {
                        const ssid = modelData.ssid
                        Prompt.ask("WIFI // 暗号", "PASSWORD FOR " + ssid.toUpperCase(), true,
                                   (password) => Wifi.connectWithPassword(ssid, password))
                    }

                    HoverHandler { id: wifiHover }

                    // Name: click to connect (NetworkManager picks the band)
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
                                // Click the network you're on = disconnect
                                if (wifiRow.connected) { Wifi.disconnect(modelData.ssid); return }
                                if (wifiRow.needsPassword) wifiRow.askPassword()
                                else Wifi.connect(modelData.ssid, "")
                            }
                        }
                        HoverHandler { cursorShape: Qt.PointingHandCursor }
                    }

                    // While connecting, the buttons make room for LINKING…
                    Text
                    {
                        visible: wifiRow.busy
                        text: "LINKING…"
                        color: Theme.active
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Band buttons: lit = the band you're on. Dim = this network has no such band.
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

                    // LOCK button:
                    //   cyan "LOCK"    = unlocked, click to lock it to the band you're on
                    //   red  "LOCKED"  = stays on its band; click to unlock (works on any saved network)
                    //   faded          = can't lock from here (not the network you're on)
                    //   invisible      = not saved, so there's nothing to lock (keeps its space)
                    CutButton
                    {
                        visible: !wifiRow.busy
                        text: wifiRow.locked ? "LOCKED" : "LOCK"
                        width: Theme.unit * 8                   // same width for LOCK and LOCKED, so rows line up
                        enabled: wifiRow.known && (wifiRow.locked || wifiRow.connected)
                        opacity: !wifiRow.known ? 0 : (enabled ? 1 : 0.25)
                        selected: true
                        accent: wifiRow.locked ? Theme.warn : Theme.info
                        selectedText: Theme.bg
                        onClicked: wifiRow.locked ? Wifi.unlock(modelData.ssid) : Wifi.toggleLock(modelData.ssid)
                    }

                    // Signal as segments: same component as the batteries
                    SegmentBar
                    {
                        value: modelData.signal
                        color: modelData.signal >= 60 ? Theme.ok
                             : modelData.signal >= 35 ? Theme.active
                             : Theme.warn
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Orange lock icon = new secured network: click it to type the password
                    Text
                    {
                        visible: wifiRow.needsPassword
                        text: "\u{F033E}"
                        color: Theme.active
                        font.family: Theme.fontIcon
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }

                    // Red FORGET on saved networks, shown while hovering the row.
                    // Asks first: the saved password is deleted too.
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
                            Prompt.confirm("WIFI // 削除",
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
