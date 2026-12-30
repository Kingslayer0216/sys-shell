pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs

// Screenshots and recordings. CaptureBar picks what to do; this runs scripts/capture.sh.
// SUPER + SHIFT + S opens the bar, SUPER + SHIFT + R stops a recording (keybinds.lua sends both).
Singleton
{
    // --- What the capture bar has picked ---
    property bool barOpen: false
    property var barScreen: null            // the screen whose camera button opened the bar
    property string mode: "snip"            // "snip" or "record"
    property string target: "region"        // "region", "window", "screen" or "all"
    property bool edit: true                // snip: open the editor (satty) after
    property bool pcAudio: true             // record: the PC's sound
    property bool mic: false                // record: the microphone

    // Recording "all" screens isn't supported (yet): fall back to one screen
    onModeChanged: if (mode === "record" && target === "all") target = "screen"

    // --- Recording state ---
    readonly property bool recording: recorder.running
    property int recordSeconds: 0

    // 75 → "01:15"
    function recordTime()
    {
        const m = Math.floor(recordSeconds / 60)
        const s = recordSeconds % 60
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0")
    }

    // GO: close the bar first, then capture a moment later, or the bar ends up in the picture
    function go()
    {
        barOpen = false
        startDelay.restart()
    }

    Timer
    {
        id: startDelay
        interval: 250
        // Not "start()": inside a Timer that name means the Timer's own start
        onTriggered: runCapture()
    }

    function runCapture()
    {
        // "bash script ..." instead of "script ...": works even if the file isn't executable
        const script = Quickshell.shellDir + "/scripts/capture.sh"
        if (mode === "snip")
        {
            snipper.command = ["bash", script, "snip", target].concat(edit ? ["edit"] : [])
            snipper.running = true
        }
        else
        {
            let options = []
            if (pcAudio) options.push("pc")
            if (mic) options.push("mic")
            recorder.command = ["bash", script, "record", target].concat(options)
            recordSeconds = 0
            recorder.running = true
        }
    }

    // Right click on a camera button: snip the main screen (where games run) right away,
    // no bar, no editor. The file still lands in Screenshots and on the clipboard.
    function quickSnip()
    {
        const script = Quickshell.shellDir + "/scripts/capture.sh"
        snipper.command = ["bash", script, "snip", "output", Config.mainScreen.name]
        snipper.running = true
    }

    // SIGINT (2) = what Ctrl+C sends: gpu-screen-recorder saves the video and quits
    function stop()
    {
        if (recorder.running) recorder.signal(2)
    }

    Process
    {
        id: snipper
        // Show the script's errors in the qs log
        stderr: StdioCollector { onStreamFinished: if (text !== "") console.warn("capture:", text) }
    }

    Process
    {
        id: recorder
        property string file: ""

        stderr: StdioCollector { onStreamFinished: if (text !== "") console.warn("capture:", text) }

        // The script prints where the video goes, right before recording starts
        stdout: SplitParser { onRead: (line) => recorder.file = line }

        onExited: (code) =>
        {
            if (recorder.file !== "")
                Quickshell.execDetached(["notify-send", "-a", "CAPTURE", "RECORDING SAVED", recorder.file])
            recorder.file = ""
        }
    }

    // The REC clock in the bar
    Timer
    {
        interval: 1000
        running: recorder.running
        repeat: true
        onTriggered: recordSeconds++
    }

    // --- Shortcuts ---
    GlobalShortcut
    {
        name: "capture"
        description: "Open the capture bar"
        onPressed: barOpen = !barOpen
    }

    GlobalShortcut
    {
        name: "record"
        description: "Stop the recording, or open the capture bar on RECORD"
        onPressed:
        {
            if (recording) stop()
            else
            {
                mode = "record"
                barOpen = true
            }
        }
    }
}
