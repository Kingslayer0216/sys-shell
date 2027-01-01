
pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

Singleton
{
    // Optional fixed job per monitor name, from ~/.config/sys-shell/monitors.json:
    //   { "DP-1": "main", "DP-2": "telemetry", "HDMI-A-1": "media" }
    // Screens not in the file (or no file at all) get a job automatically, by shape.
    // Kept outside the repo: it's one machine's own layout.
    property var fixedRoles: ({})

    FileView
    {
        path: Quickshell.env("HOME") + "/.config/sys-shell/monitors.json"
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

    // The job of a screen: monitors.json if it lists this screen, else automatic
    function screenRole(screen)
    {
        return fixedRoles[screen.name] ?? autoRole(screen)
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