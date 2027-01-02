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
    property alias nightStyle: adapter.nightStyle
    property alias nightDim: adapter.nightDim
    property alias nightAuto: adapter.nightAuto
    property alias nightLat: adapter.nightLat
    property alias nightLon: adapter.nightLon
    property alias nightFade: adapter.nightFade
    property alias nightSunsetDim: adapter.nightSunsetDim
    property alias nightSunsetTemp: adapter.nightSunsetTemp
    property alias nightWake: adapter.nightWake
    property alias nightBedHours: adapter.nightBedHours
    property alias nightProfiles: adapter.nightProfiles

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

        // --- Saving without lag ---
    // A slider changes a value many times a second; write once it's been still for a moment
    property bool saving: false

    Timer
    {
        id: saveDelay
        interval: 400
        onTriggered:
        {
            root.saving = true
            settingsFile.writeAdapter()
        }
    }

    // The file watcher fires just after the save; keep ignoring it that long
    Timer
    {
        id: savedDelay
        interval: 300
        onTriggered: root.saving = false
    }

    FileView
    {
        id: settingsFile
        path: root.dir + "/settings.json"
        watchChanges: true                  // edits by hand show up right away
        printErrors: false                  // no file on the first start, that's fine

        // Only hand edits reload. Our own save also changes the file, and
        // re-reading it mid-drag reset the slider and saved again (the lag)
        onFileChanged: if (!root.saving) reload()
        onAdapterUpdated: saveDelay.restart()   // a value changed in the shell → save soon
        onLoadFailed: writeAdapter()            // first start: write the defaults
        onSaved: savedDelay.restart()

        JsonAdapter
        {
            id: adapter
            property string labelStyle: "mix"   // kanji, katakana, mix, off
            property bool nightMode: false
            property int nightTemp: 4000        // BEDTIME (and ON) warmth, kelvin: 6500 = normal
            property string nightStyle: "dim"   // warm (orange), dim (darker) or both
            property int nightDim: 70           // BEDTIME (and ON) brightness, percent: 100 = normal
            property bool nightAuto: false      // follow the sun instead of the ON/OFF button
            property real nightLat: 999         // location for the sun times; 999 = not set yet
            property real nightLon: 999
            property int nightFade: 60          // minutes each fade takes (sunset, bedtime, wake, sunrise)
            property int nightSunsetDim: 85     // SUNSET level brightness, percent
            property int nightSunsetTemp: 5000  // SUNSET level warmth, kelvin
            property string nightWake: "07:00"  // wake-up time; bedtime ends here
            property int nightBedHours: 9       // bedtime starts this many hours before waking
            property var nightProfiles: []      // saved profiles, see NightLight.saveProfile
            property var games: []              // see Games.qml
        }
    }
}
