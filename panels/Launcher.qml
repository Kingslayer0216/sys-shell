import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import qs.components
import qs

// App launcher: a box in the middle of the screen with a search field.
// Opened by a Hyprland keybind (global, quickshell:launcher). Escape or click outside closes.
PanelWindow
{
    id: root
    property bool open: false
        // All apps, A–Z (noDisplay = helper entries that menus should hide)
    property var apps: DesktopEntries.applications.values
                       .filter(a => !a.noDisplay)
                       .sort((a, b) => a.name.localeCompare(b.name))

    // Apps matching the search, by name or type ("browser" finds Zen)
    property var results:
    {
        const q = search.text.toLowerCase()
        return apps.filter(a => a.name.toLowerCase().includes(q)
                             || (a.genericName ?? "").toLowerCase().includes(q))
    }

    function launch(app)
    {
        if (!app) return
        app.execute()
        root.open = false
    }

    visible: open

    // Whole screen, on top, takes the keyboard (same recipe as PromptWindow)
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
    WlrLayershell.namespace: "sys-shell-launcher"
    color: Qt.rgba(0, 0, 0, 0.55)

    // The keybind: Hyprland sends "quickshell:launcher" here
    GlobalShortcut
    {
        name: "launcher"
        description: "Open or close the app launcher"
        onPressed: root.open = !root.open
    }

    // On open: empty search, cursor in the field
    onVisibleChanged:
    {
        if (!visible) return
        search.text = ""
        search.forceActiveFocus()
    }

    // Click outside the box closes
    MouseArea
    {
        anchors.fill: parent
        onClicked: root.open = false
    }

    // --- The box ---
    CutPanel
    {
        id: box
        anchors.centerIn: parent
        width: 560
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
        spacing: Theme.unit

               // --- Header: title + app count ---
        Item
        {
            width: parent.width
            height: launchTitle.height

            Text
            {
                id: launchTitle
                text: "LAUNCH // 起動"
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                anchors.right: parent.right
                text: String(root.results.length).padStart(3, "0") + " APPS"
                color: Theme.info
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

          // --- Search field ---
        Item
        {
            width: parent.width
            height: Theme.unit * 4

            CutPanel
            {
                anchors.fill: parent
                fill: Theme.panel
                stroke: Theme.info
            }
            Text
            {
                id: searchMark
                text: ">"
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2
                anchors.left: parent.left
                anchors.leftMargin: Theme.unit
                anchors.verticalCenter: parent.verticalCenter
            }
            TextInput
            {
                id: search
                anchors.left: searchMark.right
                anchors.right: parent.right
                anchors.margins: Theme.unit
                anchors.verticalCenter: parent.verticalCenter
                clip: true
                color: Theme.text
                font.family: Theme.font
                font.pixelSize: Theme.fontSize + 2

                Keys.onEscapePressed: root.open = false
                Keys.onUpPressed: list.decrementCurrentIndex()
                Keys.onDownPressed: list.incrementCurrentIndex()
                Keys.onReturnPressed: root.launch(root.results[list.currentIndex])
                Keys.onEnterPressed: root.launch(root.results[list.currentIndex])     // keypad Enter
                onTextChanged: list.currentIndex = 0       // new search: back to the top match

                Text
                {
                    visible: search.text === ""
                    text: "SEARCH APPS"
                    color: Theme.dim
                    font: search.font
                }
            }
        }

                // --- Results ---
        ListView
        {
            id: list
            width: parent.width
            height: Theme.unit * 5 * 8          // 8 rows visible, scroll for more
            clip: true
            model: root.results
            highlightMoveDuration: 0            // selection jumps, no slide

            delegate: Item
            {
                id: row
                required property var modelData
                required property int index
                property bool current: ListView.isCurrentItem

                width: list.width
                height: Theme.unit * 5

                // Selected row
                CutPanel
                {
                    anchors.fill: parent
                    visible: row.current
                    fill: Theme.panel
                    stroke: Theme.active
                }

                Image
                {
                    id: icon
                    source: Quickshell.iconPath(row.modelData.icon, true)    // true: "" if the icon is missing
                    width: Theme.unit * 3
                    height: Theme.unit * 3
                    sourceSize.width: width             // load the icon at this size, not full size
                    sourceSize.height: height
                    anchors.left: parent.left
                    anchors.leftMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text
                {
                    text: row.modelData.name
                    color: row.current ? Theme.active : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize + 1
                    anchors.left: icon.right
                    anchors.leftMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }
                Text
                {
                    text: (row.modelData.genericName ?? "").toUpperCase()
                    color: Theme.dim
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    anchors.right: parent.right
                    anchors.rightMargin: Theme.unit
                    anchors.verticalCenter: parent.verticalCenter
                }

                HoverHandler { onHoveredChanged: if (hovered) list.currentIndex = row.index }
                TapHandler { onTapped: root.launch(row.modelData) }
            }
        }
    }
}