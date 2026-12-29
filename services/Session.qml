pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs

// Which bar has the power menu open. One place, so the power key and
// the ⏻ button on every bar share it.
Singleton
{
    property bool open: false
    property var screen: null           // the screen whose bar shows the menu

    // From a bar's ⏻ button: open there, or close if it's already open there
    function toggle(onScreen)
    {
        if (open && screen === onScreen) open = false
        else
        {
            screen = onScreen
            open = true
        }
    }

    function close()
    {
        open = false
    }
        // Anyone can ask for a lock (the power menu, SUSPEND); LockScreen listens
    signal lockRequested()

    function lock()
    {
        open = false
        lockRequested()
    }

    // Power button, SUPER + X, CTRL + ALT + Delete (keybinds.lua sends quickshell:session)
    GlobalShortcut
    {
        name: "session"
        description: "Open the power menu"
        onPressed: toggle(Config.mainScreen)
    }
}