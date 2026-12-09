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

    // Screens from left to right
    function sortedScreens()
    {
        return Quickshell.screens.slice().sort((a, b) => a.x - b.x)
    }

    // Position from the left: 0, 1, 2...
    function screenIndex(screen)
    {
        return sortedScreens().indexOf(screen)
    }

    // Same, from a monitor name like "DP-1" (Hyprland gives names, not screens)
    function screenIndexByName(name)
    {
        return sortedScreens().findIndex(s => s.name === name)
    }

    // The job of a screen, by position. Extra screens get the main bar.
    function screenRole(screen)
    {
        return ["main", "telemetry", "media"][screenIndex(screen)] ?? "main"
    }

    // Is there a screen with the telemetry role right now?
    // Updates by itself when a monitor is plugged in or out.
    readonly property bool hasTelemetryScreen:
        Quickshell.screens.some(s => screenRole(s) === "telemetry")
}
