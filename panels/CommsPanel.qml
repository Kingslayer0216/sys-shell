import QtQuick
import Quickshell
import Quickshell.Bluetooth
import qs.components
import qs.services
import qs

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
    implicitWidth: 300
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

                    HoverHandler { id: rowHover; cursorShape: Qt.PointingHandCursor }
                    TapHandler
                    {
                        onTapped:
                        {
                            if (busy) return
                            modelData.connected ? modelData.disconnect() : modelData.connect()
                        }
                    }
                    
                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: (modelData.connected ? "▶ " : "  ") + modelData.name.toUpperCase()
                        color: modelData.connected ? Theme.info : Theme.text
                        scrolling: rowHover.hovered
                        anchors.verticalCenter: parent.verticalCenter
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
                            return v ? "BT " + v : "BT"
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
                }
            }
                        // --- New devices found while scanning ---
            KanjiLabel
            {
                visible: root.adapter?.discovering ?? false
                text: "FOUND // 発見"
                color: Theme.dim
            }

            Repeater
            {
                // Only devices with a real name: scanning also finds lots of nameless BLE junk
                model: Bluetooth.devices.values.filter(d => !d.paired && d.deviceName)

                delegate: Row
                {
                    required property var modelData
                    spacing: Theme.unit

                    TapHandler { onTapped: if (!modelData.pairing) modelData.pair() }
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
                model: DeviceStats.devices.filter(d => d.source !== "bluetooth")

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

            // Band: [2.4G] [5G] = where you are (click to switch), LOCK = stay there
            Row
            {
                visible: Wifi.enabled && Wifi.current !== ""
                spacing: Theme.unit
                CutButton { text: "2.4G"; selected: Wifi.currentBand === "2.4G"; onClicked: Wifi.switchBand("2.4G") }
                CutButton { text: "5G";   selected: Wifi.currentBand === "5G";   onClicked: Wifi.switchBand("5G") }
                CutButton
                {
                    text: "LOCK"
                    selected: Wifi.locked           // lit (cyan) = locked to this band
                    accent: Theme.info
                    selectedText: Theme.bg
                    onClicked: Wifi.toggleLock()
                }
                KanjiLabel { text: "帯域"; anchors.verticalCenter: parent.verticalCenter }
            }

            // Scan while this tab is open (every 10 s), not all the time
            Timer
            {
                interval: 10000
                running: root.visible && root.tab === 2
                repeat: true
                triggeredOnStart: true
                onTriggered:
                {
                    Wifi.scan()
                    Wifi.readBand()
                }
            }

            Text
            {
                visible: Wifi.enabled && wifiRepeater.count === 0
                text: "SCANNING…"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }

            // The network list
            Repeater
            {
                id: wifiRepeater
                model: Wifi.enabled ? Wifi.networks : []

                delegate: Row
                {
                    required property var modelData
                    property bool known: Wifi.saved.includes(modelData.ssid)
                    property bool needsPassword: modelData.secure && !known
                    property bool busy: Wifi.connecting === modelData.ssid
                    spacing: Theme.unit

                    // Click: connect (not to the one you're on, and not yet to new secured ones)
                    TapHandler
                    {
                        onTapped: if (!modelData.inUse && !needsPassword) Wifi.connect(modelData.ssid)
                    }
                    HoverHandler { id: wifiHover; cursorShape: Qt.PointingHandCursor }

                    ScrollText
                    {
                        width: Theme.unit * 14
                        text: (modelData.inUse ? "▶ " : "  ") + modelData.ssid.toUpperCase()
                        color: modelData.inUse ? Theme.info
                             : Wifi.failed === modelData.ssid ? Theme.warn
                             : Theme.text
                        scrolling: wifiHover.hovered
                        anchors.verticalCenter: parent.verticalCenter
                    }
                    Text
                    {
                        text: busy ? "LINKING…" : modelData.band
                        color: busy ? Theme.active : Theme.dim
                        width: Theme.unit * 5
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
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
                    // Lock: dim = saved (one click), orange = needs a password (next step)
                    Text
                    {
                        visible: modelData.secure
                        text: "\u{F033E}"
                        color: needsPassword ? Theme.active : Theme.dim
                        font.family: Theme.fontIcon
                        font.pixelSize: Theme.fontSize
                        anchors.verticalCenter: parent.verticalCenter
                    }
                }
            }
        }
    }
}