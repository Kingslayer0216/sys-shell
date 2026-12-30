import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Services.Notifications
import qs.components
import qs.services
import qs

// Notification popups: top right of the main screen, under the bar, newest on top.
// Click one to close it. It closes by itself after a few seconds; critical ones stay.
PanelWindow
{
    id: root
    screen: Config.mainScreen
    visible: Notifs.popups.length > 0

    anchors
    {
        top: true
        right: true
    }
    margins
    {
        top: Theme.unit
        right: Theme.unit
    }
    exclusionMode: ExclusionMode.Normal         // sits under the bar, doesn't push windows
    WlrLayershell.layer: WlrLayer.Top           // Top, not Overlay: hidden behind fullscreen games
    WlrLayershell.namespace: "sys-shell-notifications"
    color: "transparent"

    implicitWidth: 380
    implicitHeight: column.height

    Column
    {
        id: column
        width: parent.width
        spacing: Theme.unit

        Repeater
        {
            model: Notifs.popups

            delegate: Item
            {
                id: card
                required property var modelData
                property var n: modelData
                property bool critical: n.urgency === NotificationUrgency.Critical
                property color accent: critical ? Theme.warn
                                     : n.urgency === NotificationUrgency.Low ? Theme.dim
                                     : Theme.active
                property string icon: Notifs.iconFor(n)

                width: column.width
                height: Math.max(content.height, iconImage.height) + Theme.unit * 3

                // Click anywhere on the card: close it. Declared first, so the
                // action buttons on top of it get their clicks before it does.
                MouseArea
                {
                    anchors.fill: parent
                    cursorShape: Qt.PointingHandCursor
                    onClicked: card.n.dismiss()
                }

                HoverHandler { id: hover }

                // Closes by itself: the app's own time if it sent one, else 6 s.
                // Paused while the mouse is over it; critical ones wait for a click.
                Timer
                {
                    interval: card.n.expireTimeout > 0 ? card.n.expireTimeout * 1000 : 6000
                    running: !card.critical && !hover.hovered
                    onTriggered: card.n.expire()
                }

                CutPanel
                {
                    anchors.fill: parent
                    fill: Theme.bg
                    stroke: card.accent
                    cut: 10
                }

                Image
                {
                    id: iconImage
                    visible: card.icon !== ""
                    source: card.icon
                    width: visible ? Theme.unit * 5 : 0
                    height: width
                    sourceSize.width: Theme.unit * 5
                    sourceSize.height: Theme.unit * 5
                    fillMode: Image.PreserveAspectFit
                    anchors.left: parent.left
                    anchors.top: parent.top
                    anchors.margins: Theme.unit * 1.5
                }

                Column
                {
                    id: content
                    anchors.left: iconImage.visible ? iconImage.right : parent.left
                    anchors.right: parent.right
                    anchors.top: parent.top
                    anchors.margins: Theme.unit * 1.5
                    spacing: Theme.unit / 2

                    // APP NAME // 通知
                    Row
                    {
                        spacing: Theme.unit / 2
                        Text
                        {
                            text: (card.n.appName || "SYSTEM").toUpperCase()
                            color: card.accent
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize - 1
                            font.letterSpacing: 2
                        }
                        KanjiLabel { text: Labels.get(card.critical ? "warning" : "notify") === "" ? "" : "// " + Labels.get(card.critical ? "warning" : "notify") }
                    }

                    Text
                    {
                        width: parent.width
                        text: card.n.summary
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 1
                        elide: Text.ElideRight
                    }

                    Text
                    {
                        visible: card.n.body !== ""
                        width: parent.width
                        text: card.n.body
                        textFormat: Text.PlainText      // no HTML from apps
                        color: Theme.dim
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize
                        wrapMode: Text.Wrap
                        maximumLineCount: 4
                        elide: Text.ElideRight
                    }

                    // Action buttons ("Reply", "Open"...). MouseArea keeps the click,
                    // so pressing one doesn't also close the card underneath.
                    Row
                    {
                        visible: card.n.actions.length > 0
                        spacing: Theme.unit / 2

                        Repeater
                        {
                            model: card.n.actions
                            delegate: Item
                            {
                                id: action
                                required property var modelData
                                width: actionText.implicitWidth + Theme.unit * 2
                                height: Theme.unit * 2.5

                                CutPanel
                                {
                                    anchors.fill: parent
                                    fill: actionMouse.containsMouse ? card.accent : Theme.panel
                                    stroke: Theme.line
                                }
                                Text
                                {
                                    id: actionText
                                    anchors.centerIn: parent
                                    text: action.modelData.text.toUpperCase()
                                    color: Theme.text
                                    font.family: Theme.font
                                    font.pixelSize: Theme.fontSize - 1
                                }
                                MouseArea
                                {
                                    id: actionMouse
                                    anchors.fill: parent
                                    hoverEnabled: true
                                    cursorShape: Qt.PointingHandCursor
                                    onClicked: action.modelData.invoke()
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
