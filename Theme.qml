pragma Singleton
import QtQuick
import Quickshell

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
    // --- Fonts ---
    readonly property string font: "Share Tech Mono"
    readonly property string fontJp: "Noto Sans CJK JP"
    readonly property int fontSize: 12
    readonly property int kanjiOffset: 1
    // --- Spacing ---
    readonly property int unit: 8              // use multiples of this
    readonly property int barHeight: 32

    property string level: (cpu > 90 || mem > 90) ? "WARNING" : (cpu > 70 || mem > 70) ? "CAUTION" : "NOMINAL"
}