
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton
{
    // Optional fixed job per monitor, from ~/.config/sys-shell/monitors.json:
    //   { "URW1VA8Z": "main", "7JK8G68V1PCL": "telemetry", "SE790C": "media" }
    // The SETTINGS window writes this file (DISPLAYS tab), keyed by screenKey().
    // Screens not in the file (or no file at all) get a job automatically, by shape.
    // Kept outside the repo: it's one machine's own layout.
    property var fixedRoles: ({})
    readonly property string configDir: Quickshell.env("HOME") + "/.config/sys-shell"

    // The folder may not exist before the first save
    Process
    {
        command: ["mkdir", "-p", configDir]
        running: true
    }

    FileView
    {
        id: monitorsFile
        path: configDir + "/monitors.json"
        printErrors: false          // no file = all automatic, that's fine
        watchChanges: true          // edit the file and the bars move right away
        onFileChanged: reload()
        onLoaded:
        {
            try
            {
                fixedRoles = JSON.parse(text())
            }
            catch (e)
            {
                console.warn("config: monitors.json is broken, using automatic roles")
                fixedRoles = {}
            }
        }
    }

    // What kind of screen is this?
    function screenType(screen)
    {
        if (screen.name.startsWith("eDP")) return "laptop"
        if (screen.height > screen.width) return "vertical"
        if (screen.width / screen.height >= 2.1) return "ultrawide"
        return "normal"
    }

    // Screens left to right. Two at the same x (stacked): the top one first.
    function sortedScreens()
    {
        return Quickshell.screens.slice().sort((a, b) => a.x - b.x || a.y - b.y)
    }

    // Position: 0, 1, 2...
    function screenIndex(screen)
    {
        return sortedScreens().indexOf(screen)
    }

    // Same, from a monitor name like "DP-1" (Hyprland gives names, not screens)
    function screenIndexByName(name)
    {
        return sortedScreens().findIndex(s => s.name === name)
    }

    // Automatic job, by shape: the biggest screen is main, a portrait screen
    // (or the next one from the left) gets telemetry, the rest media.
    function autoRole(screen)
    {
        const screens = sortedScreens()
        if (screens.length === 1) return "main"

        // Most pixels wins; on a tie the leftmost
        const main = screens.reduce((best, s) => s.width * s.height > best.width * best.height ? s : best)
        if (screen === main) return "main"

        const others = screens.filter(s => s !== main)
        const telemetry = others.find(s => s.height > s.width) ?? others[0]
        if (screen === telemetry) return "telemetry"

        return "media"
    }

    // What monitors.json calls a screen: its serial number (follows the monitor to any
    // port), else its model (some monitors report no serial), else its port name.
    function screenKey(screen)
    {
        if (screen.serialNumber !== "") return screen.serialNumber
        if (screen.model !== "") return screen.model
        return screen.name
    }

    // The job of a screen: monitors.json (by key, or by port name if written by hand), else automatic
    function screenRole(screen)
    {
        return fixedRoles[screenKey(screen)] ?? fixedRoles[screen.name] ?? autoRole(screen)
    }

    // Is this screen's job pinned in monitors.json, or automatic?
    function isFixed(screen)
    {
        return (screenKey(screen) in fixedRoles) || (screen.name in fixedRoles)
    }

    // Pin a job ("main", "telemetry", "media"), or "auto" to let the rules decide. Saves right away.
    function setRole(screen, role)
    {
        let copy = Object.assign({}, fixedRoles)
        delete copy[screen.name]                // old hand-written entries for this screen
        delete copy[screen.model]
        delete copy[screen.serialNumber]
        if (role !== "auto") copy[screenKey(screen)] = role
        fixedRoles = copy
        monitorsFile.setText(JSON.stringify(copy, null, 4))
    }

    // Is there a screen with the telemetry role right now?
    readonly property bool hasTelemetryScreen:
        Quickshell.screens.some(s => screenRole(s) === "telemetry")
            // The screen for things that should show only once (notifications): the first main screen
    readonly property var mainScreen:
        sortedScreens().find(s => screenRole(s) === "main") ?? Quickshell.screens[0]

    // Dashboard tabs, in order. Remove a name to hide that tab, move one to reorder.
    // All of them: home, media, alerts, week, focus, wall, system
    readonly property var dashboardTabs: ["home", "media", "alerts", "week", "focus", "wall", "system"]
}
