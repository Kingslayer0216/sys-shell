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
}