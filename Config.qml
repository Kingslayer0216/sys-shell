pragma Singleton
import QtQuick
import Quickshell

Singleton
{
    // What kind of screen is this?
    function screenType(screen)
    {
        if (screen.name.startsWith("eDP")) return "laptop"
        if (screen.height > screen.width) return "vertical"
        if (screen.width / screen.height >= 2.1) return "ultrawide"
        return "normal"
    }

    // Which job does this screen get? Sorted left to right.
    function screenRole(screen)
    {
        const sorted = Quickshell.screens.slice().sort((a, b) => a.x - b.x)
        const index = sorted.indexOf(screen)
        const roles = ["main", "telemetry", "media"]
        return roles[index] ?? "main"
    }
        // Position of a screen from the left: 0, 1, 2...
    function screenIndex(screen)
    {
        const sorted = Quickshell.screens.slice().sort((a, b) => a.x - b.x)
        return sorted.indexOf(screen)
    }

    // Same, but from a monitor name like "DP-1" (Hyprland gives names, not screens)
    function screenIndexByName(name)
    {
        const sorted = Quickshell.screens.slice().sort((a, b) => a.x - b.x)
        return sorted.findIndex(s => s.name === name)
    }

    // Is there a screen with the telemetry role right now?
    // Updates by itself when a monitor is plugged in or out.
    readonly property bool hasTelemetryScreen:
        Quickshell.screens.some(s => screenRole(s) === "telemetry")
}
