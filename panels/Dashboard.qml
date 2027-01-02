import QtQuick
import Quickshell
import qs.components
import qs.services
import qs

// The dashboard: drops down when you click the target in the middle of the bar.
// Tabs like the launcher's. Which tabs show, and in what order, comes from
// Config.dashboardTabs, so people can drop the ones they don't want.
// Each tab is its own file in panels/dashboard/, loaded only while it's open.
// The SETTINGS button asks the bar to close this and open the settings window.
PopupWindow
{
    id: root
    implicitWidth: Theme.unit * 90          // 720 px
    implicitHeight: content.height + Theme.unit * 4
    color: "transparent"

    // Every tab there is. file "" = not built yet (shows a placeholder).
    property var allTabs: ({
        home:   { name: "HOME",   label: "home",   file: "" },
        media:  { name: "MEDIA",  label: "music",  file: "MediaTab.qml" },
        alerts: { name: "ALERTS", label: "notify", file: "" },
        week:   { name: "WEEK",   label: "week",   file: "" },
        focus:  { name: "FOCUS",  label: "focus",  file: "" },
        wall:   { name: "WALL",   label: "wall",   file: "" },
        system: { name: "SYSTEM", label: "system", file: "" }
    })

    // The tabs to show: Config's list, skipping names that don't exist
    property var tabs: Config.dashboardTabs.filter(key => key in allTabs).map(key => allTabs[key])
    property int tab: 0
    property var current: tabs[tab] ?? null

    signal settingsRequested()

    CutPanel
    {
        anchors.fill: parent
        fill: Theme.bg
        stroke: Theme.line
        cut: 12
    }

    Column
    {
        id: content
        anchors.top: parent.top
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.margins: Theme.unit * 2
        spacing: Theme.unit * 1.5

        // --- Header: title + the open tab's name ---
        Item
        {
            width: parent.width
            height: title.height

            Text
            {
                id: title
                text: Labels.title("DASHBOARD", "dashboard")
                color: Theme.active
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
            Text
            {
                anchors.right: parent.right
                text: root.current ? Labels.title(root.current.name, root.current.label) : ""
                color: Theme.info
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
            }
        }

        // --- Tabs, and the settings button on the right ---
        Item
        {
            width: parent.width
            height: settingsButton.height

            Row
            {
                spacing: Theme.unit / 2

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

            CutButton
            {
                id: settingsButton
                anchors.right: parent.right
                text: "⚙ SETTINGS"
                accent: Theme.info
                onClicked: root.settingsRequested()
            }
        }

        // --- The open tab ---
        Item
        {
            width: parent.width
            height: Math.max(page.item ? page.item.implicitHeight : 0, Theme.unit * 30)

            // Only exists while the dashboard is open, so closed tabs cost nothing
            Loader
            {
                id: page
                anchors.left: parent.left
                anchors.right: parent.right
                active: root.visible && (root.current?.file ?? "") !== ""
                source: active ? Qt.resolvedUrl("dashboard/" + root.current.file) : ""
            }

            // Tabs that aren't built yet
            Text
            {
                anchors.centerIn: parent
                visible: !page.active
                text: "NO SIGNAL // TAB NOT BUILT YET"
                color: Theme.dim
                font.family: Theme.font
                font.pixelSize: Theme.fontSize
                font.letterSpacing: 2
            }
        }
    }
}
