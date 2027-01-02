pragma Singleton
import QtQuick
import Quickshell

// Night mode (like f.lux) through hyprsunset: warmer colors on every screen.
// Works on all monitors, DDC or not, because Hyprland does it, not the monitor.
// The values live in Settings (nightMode, nightTemp); this just applies them.
Singleton
{
    id: root

    // Starts hyprsunset if it isn't running (it's a small daemon hyprctl talks to)
    function start()
    {
        Quickshell.execDetached(["sh", "-c", "command -v hyprsunset >/dev/null && { pgrep -x hyprsunset >/dev/null || hyprsunset; }"])
        startDelay.restart()
    }

    // hyprsunset needs a moment before it answers
    Timer
    {
        id: startDelay
        interval: 1000
        onTriggered: root.apply()
    }

    function apply()
    {
        if (Settings.nightMode)
            Quickshell.execDetached(["hyprctl", "hyprsunset", "temperature", String(Settings.nightTemp)])
        else
            Quickshell.execDetached(["hyprctl", "hyprsunset", "identity"])     // back to normal colors
    }

        // --- Apply when a setting changes ---
    // The slider sends lots of values, so wait until it's still for a moment
    Timer
    {
        id: applyDelay
        interval: 150
        onTriggered: root.apply()
    }

    Connections
    {
        target: Settings
        function onNightModeChanged() { applyDelay.restart() }
        function onNightTempChanged() { applyDelay.restart() }
    }
}
