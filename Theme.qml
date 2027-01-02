pragma Singleton
import QtQuick
import Quickshell
import "services"

Singleton {
    // --- Base ---
    readonly property color bg: "#0b0d12"      // near-black background
    readonly property color panel: "#11151d"   // slightly lighter surfaces
    readonly property color line: "#2a3140"    // thin 1px borders
    readonly property color text: "#d8dee9"    // normal text
    readonly property color dim: "#7d8798"     // labels, secondary text

    // --- Signals (each has a job) ---
    readonly property color active: "#ff6a00"  // orange: active / selected
    readonly property color info: "#00d9ff"    // cyan: information
    readonly property color ok: "#c6ff00"      // green: OK / nominal
    readonly property color warn: "#ff2e4d"    // red: warning
    readonly property color kanji: "#4fa3b8"   // muted cyan: Japanese labels
        // --- Monitor colors (active workspace on monitor 1, 2, 3, 4) ---
    readonly property color monitor1: active        // orange
    readonly property color monitor2: "#ff3df0"     // magenta
    readonly property color monitor3: "#9d7bff"     // violet
    readonly property color monitor4: "#ffc400"     // amber
    readonly property var monitorColors: [monitor1, monitor2, monitor3, monitor4]
    readonly property int kanjiOffset: 1

    // Japanese labels: "kanji", "katakana", "mix" or "off" (see Labels.qml)
    // Set in ~/.config/sys-shell/settings.json (see services/Settings.qml)
    readonly property string labelStyle: Settings.labelStyle

    // --- Fonts ---
    readonly property string font: "Share Tech Mono"
    readonly property string fontJp: "Noto Sans CJK JP"
    readonly property string fontIcon: "JetBrainsMono Nerd Font"
    readonly property int fontSize: 12

    // --- Spacing ---
    readonly property int unit: 8              // use multiples of this
    readonly property int barHeight: 32

    // --- Color helpers (so the same rules aren't copied everywhere) ---

    // Batteries: low is bad. Red under 15%, orange under 30%, green otherwise.
    function batteryColor(value)
    {
        return value < 15 ? warn : value < 30 ? active : ok
    }

    // Loads and temps: high is bad. Red over "warning", orange over "caution",
    // normal text otherwise. Example: Theme.loadColor(SystemStats.cpu, 70, 90)
    function loadColor(value, caution, warning)
    {
        return value > warning ? warn : value > caution ? active : text
    }
}