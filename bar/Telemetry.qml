import QtQuick
import Quickshell
import qs.services
import qs.components
import qs

// Telemetry readouts for the second monitor. Data from SystemStats and NetworkStats.
Row
{
    id: root
    property bool compact: false
    spacing: Theme.unit * 2

    function pct(n) { return String(n).padStart(3, "0") + "%" }
    function temp(n) { return String(n).padStart(3, "0") + "°C" }

    Readout
    {
        kanji: Labels.get("cpu"); label: "CPU"
        value: pct(SystemStats.cpu);       valueColor: Theme.loadColor(SystemStats.cpu, 70, 90)
        value2: temp(SystemStats.cpuTemp); value2Color: Theme.loadColor(SystemStats.cpuTemp, 70, 85)
        anchors.verticalCenter: parent.verticalCenter
    }
    Readout
    {
        kanji: Labels.get("mem"); label: "MEM"
        value: pct(SystemStats.mem); valueColor: Theme.loadColor(SystemStats.mem, 70, 90)
        anchors.verticalCenter: parent.verticalCenter
    }
    Readout
    {
        kanji: Labels.get("gpu"); label: "GPU"
        value: pct(SystemStats.gpuLoad);   valueColor: Theme.loadColor(SystemStats.gpuLoad, 70, 90)
        value2: temp(SystemStats.gpuTemp); value2Color: Theme.loadColor(SystemStats.gpuTemp, 75, 90)
        anchors.verticalCenter: parent.verticalCenter
    }
    Readout
    {
        label: "VRAM"
        value: pct(SystemStats.vram); valueColor: Theme.loadColor(SystemStats.vram, 70, 90)
        anchors.verticalCenter: parent.verticalCenter
    }

    Network { compact: root.compact; anchors.verticalCenter: parent.verticalCenter }
}
