import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.services
import qs

// NIGHT preview layer: while the day graph's ball is dragged or playing, this draws
// the night effect on top of every screen. Hyprland only manages ~15 real color
// changes a second, which looks choppy; drawn here, it runs at the monitor's refresh
// rate. The real screen is set to normal during the preview (NightLight.qml) and
// gets its real value back when the preview ends. Clicks go straight through.
Variants
{
    model: Quickshell.screens

    PanelWindow
    {
        id: layer
        required property var modelData
        screen: modelData

        visible: NightLight.previewing
        anchors
        {
            top: true
            bottom: true
            left: true
            right: true
        }
        exclusionMode: ExclusionMode.Ignore
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
        WlrLayershell.namespace: "sys-shell-nightpreview"
        color: "transparent"
        mask: Region {}         // nothing catches the mouse: dragging the ball keeps working

        // --- Warmth: an orange-ish tint, stronger the lower the kelvin ---
        // Not a real color filter (that needs the compositor), but close enough to judge
        Rectangle
        {
            anchors.fill: parent
            color: NightLight.tint(NightLight.previewLevel.temp)
            opacity: (6500 - NightLight.previewLevel.temp) / 4000 * 0.35
        }

        // --- Brightness: black on top, 100 % = clear, 30 % = 70 % black ---
        Rectangle
        {
            anchors.fill: parent
            color: "black"
            opacity: 1 - NightLight.previewLevel.gamma / 100
        }
    }
}
