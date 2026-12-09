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
    property string mode: "list"        // "search", "list" or "grid" (Tab cycles through them)
    readonly property bool gridMode: mode === "grid"
    // SEARCH mode = just the bar: results only show up once you type
    readonly property bool showResults: mode !== "search" || search.text !== ""
    property int columns: 6             // apps per grid row
    property int selected: 0            // the highlighted app, shared by both views
        
        // Category tabs: each lists the freedesktop categories it shows (ALL = no filter)
    property int tab: 0
    property var tabs: [
        { name: "ALL",   categories: [] },
        { name: "GAMES", categories: ["Game"] },
        { name: "DEV",   categories: ["Development"] },
        { name: "NET",   categories: ["Network"] },
        { name: "MEDIA", categories: ["AudioVideo", "Audio", "Video", "Graphics"] },
        { name: "SYS",   categories: ["System", "Settings", "Utility"] }
    ]

    // Is this app in the open tab?
    function inTab(app)
    {
        const wanted = tabs[tab].categories
        if (wanted.length === 0) return true
        const has = Array.from(app.categories ?? [])
        return wanted.some(c => has.includes(c))
    }

    // Ctrl+← / Ctrl+→: previous / next tab, wraps around
    function stepTab(step)
    {
        tab = (tab + step + tabs.length) % tabs.length
    }
    onTabChanged: selected = 0
        // All apps, A–Z (noDisplay = helper entries that menus should hide)
    property var apps: DesktopEntries.applications.values
                       .filter(a => !a.noDisplay)
                       .sort((a, b) => a.name.localeCompare(b.name))

        // Apps in the open tab that match the search, by name or type ("browser" finds Zen)
    property var results:
    {
        const q = search.text.toLowerCase()
        return apps.filter(a => inTab(a)
                             && (a.name.toLowerCase().includes(q)
                                 || (a.genericName ?? "").toLowerCase().includes(q)))
    }

    function launch(app)
    {
        if (!app) return
        app.execute()
        root.open = false
    }

    // Move the highlight; stops at the first and last app
    function move(step)
    {
        const next = selected + step
        if (next >= 0 && next < results.length) selected = next
    }

    // Scroll the open view so the highlighted app is visible
    function showSelected()
    {
        if (gridMode) grid.positionViewAtIndex(selected, GridView.Contain)
        else list.positionViewAtIndex(selected, ListView.Contain)
    }
    onSelectedChanged: showSelected()
    onModeChanged: showSelected()

    // Tab: SEARCH → LIST → GRID → SEARCH
    function nextMode()
    {
        const modes = ["search", "list", "grid"]
        mode = modes[(modes.indexOf(mode) + 1) % modes.length]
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

               // --- Header: title + app count + SEARCH / LIST / GRID ---
        Item
        {
            width: parent.width
            height: modeButtons.height

            Text
            {
                id: launchTitle
                text: "LAUNCH // 起動"
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
                anchors.verticalCenter: parent.verticalCenter
            }

            Row
            {
                id: modeButtons
                anchors.right: parent.right
                spacing: Theme.unit

                Text
                {
                    text: String(root.results.length).padStart(3, "0") + " APPS"
                    color: Theme.info
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    anchors.verticalCenter: parent.verticalCenter
                }
                CutButton
                {
                    text: "SEARCH"
                    selected: root.mode === "search"
                    onClicked: root.mode = "search"
                }
                CutButton
                {
                    text: "LIST"
                    selected: root.mode === "list"
                    onClicked: root.mode = "list"
                }
                CutButton
                {
                    text: "GRID"
                    selected: root.mode === "grid"
                    onClicked: root.mode = "grid"
                }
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
                Keys.onTabPressed: root.nextMode()

                // Up / Down: one row. In the grid a row is 6 apps.
                Keys.onUpPressed: root.move(root.gridMode ? -root.columns : -1)
                Keys.onDownPressed: root.move(root.gridMode ? root.columns : 1)

                    // Left / Right: next app in the grid, text cursor in the list. With Ctrl: switch tab.
                Keys.onLeftPressed: (event) =>
                {
                    if (event.modifiers & Qt.ControlModifier) root.stepTab(-1)
                    else if (root.gridMode) root.move(-1)
                    else event.accepted = false
                }
                Keys.onRightPressed: (event) =>
                {
                    if (event.modifiers & Qt.ControlModifier) root.stepTab(1)
                    else if (root.gridMode) root.move(1)
                    else event.accepted = false
                }

                Keys.onReturnPressed: root.launch(root.results[root.selected])
                Keys.onEnterPressed: root.launch(root.results[root.selected])     // keypad Enter
                onTextChanged: root.selected = 0       // new search: back to the top match

                Text
                {
                    visible: search.text === ""
                    text: "SEARCH APPS"
                    color: Theme.dim
                    font: search.font
                }
            }
        }
                        // --- Category tabs (hidden in SEARCH mode) ---
            Row
            {
                visible: root.mode !== "search"
                spacing: Theme.unit / 2

                Text
                {
                    text: "TABS:" + root.tabs.length
                    color: Theme.warn
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                }

                Repeater
                {
                    model: root.tabs
                    delegate: CutButton
                    {
                        required property var modelData
                        required property int index
                        text: modelData.name
                        selected: root.tab === index
                        onClicked: root.tab = index
                    }
                }
            }

                // --- Results as a list ---
        ListView
        {
            id: list
            visible: !root.gridMode && root.showResults
            width: parent.width
            // SEARCH: only as tall as the matches (max 6). LIST: same height as the grid, so the box doesn't jump.
            height: root.mode === "search" ? Math.min(root.results.length, 6) * Theme.unit * 5
                                           : Theme.unit * 44
            clip: true
            model: root.results

            delegate: Item
            {
                id: row
                required property var modelData
                required property int index
                property bool current: index === root.selected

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

                HoverHandler { onHoveredChanged: if (hovered) root.selected = row.index }
                TapHandler { onTapped: root.launch(row.modelData) }
            }
        }

                // --- Results as a grid ---
        GridView
        {
            id: grid
            visible: root.gridMode
            width: parent.width
            height: Theme.unit * 44             // 4 rows of 88 px
            clip: true
            model: root.results
            cellWidth: width / root.columns
            cellHeight: Theme.unit * 11

            delegate: Item
            {
                id: cell
                required property var modelData
                required property int index
                property bool current: index === root.selected

                width: grid.cellWidth
                height: grid.cellHeight

                // Selected app
                CutPanel
                {
                    anchors.fill: parent
                    anchors.margins: 2
                    visible: cell.current
                    fill: Theme.panel
                    stroke: Theme.active
                }

                Image
                {
                    id: cellIcon
                    source: Quickshell.iconPath(cell.modelData.icon, true)
                    width: Theme.unit * 6
                    height: Theme.unit * 6
                    sourceSize.width: width
                    sourceSize.height: height
                    anchors.horizontalCenter: parent.horizontalCenter
                    anchors.top: parent.top
                    anchors.topMargin: Theme.unit * 1.5
                }
                Text
                {
                    text: cell.modelData.name
                    color: cell.current ? Theme.active : Theme.text
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize - 1
                    anchors.top: cellIcon.bottom
                    anchors.topMargin: Theme.unit / 2
                    anchors.left: parent.left
                    anchors.right: parent.right
                    anchors.margins: 4
                    horizontalAlignment: Text.AlignHCenter
                    elide: Text.ElideRight              // long names end in …
                }

                HoverHandler { onHoveredChanged: if (hovered) root.selected = cell.index }
                TapHandler { onTapped: root.launch(cell.modelData) }
            }
        }
    }
}
