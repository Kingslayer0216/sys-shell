pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// All user settings, saved to ~/.config/sys-shell/settings.json
// Change a value anywhere (Settings.labelStyle = "kanji") and it saves by itself
Singleton
{
    id: root

        // --- Look ---
    property alias labelStyle: adapter.labelStyle

        // --- Night mode (services/NightLight.qml) ---
    property alias nightMode: adapter.nightMode
    property alias nightTemp: adapter.nightTemp

        // --- Game profiles (services/Games.qml) ---
    // [{ cls, name, profile }]. Assign a new list to change it, so it saves
    property alias games: adapter.games

            // --- Settings window ---
    // Here instead of in SettingsWindow, so the dashboard (and anything else) can open it
    property bool open: false
    property var screen: null       // which monitor it opens on (null = main)

    function toggle(onScreen)
    {
        screen = onScreen ?? null
        open = !open
    }

    // Night mode has to start with the shell, not when the settings window opens
    Component.onCompleted: NightLight.start()

        // --- The file ---
    // Built here, not from Config: services/ can't see the root folder's singletons
    readonly property string dir: (Quickshell.env("XDG_CONFIG_HOME") || Quickshell.env("HOME") + "/.config") + "/sys-shell"

    // The folder has to exist before the first save
    Process
    {
        command: ["mkdir", "-p", root.dir]
        running: true
    }

    FileView
    {
        id: settingsFile
        path: root.dir + "/settings.json"
        watchChanges: true                  // edits by hand show up right away
        printErrors: false                  // no file on the first start, that's fine

        onFileChanged: reload()
        onAdapterUpdated: writeAdapter()    // a value changed in the shell → save
        onLoadFailed: writeAdapter()        // first start: write the defaults

        JsonAdapter
        {
            id: adapter
            property string labelStyle: "mix"   // kanji, katakana, mix, off
            property bool nightMode: false
            property int nightTemp: 4000        // kelvin: 6500 = normal, lower = warmer
            property var games: []              // see Games.qml
        }
    }
}
