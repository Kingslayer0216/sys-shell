import QtQuick
import Quickshell
import qs.bar
import qs.panels
import qs.services

ShellRoot
{
    Variants
    {
        model: Quickshell.screens

        Scope
        {
            required property var modelData
            property string role: Config.screenRole(modelData)

            MainBar
            {
                screen: modelData
                visible: role !== "telemetry"
            }

            TelemetryBar
            {
                screen: modelData
                visible: role === "telemetry"
            }
        }
    }
    // One input window for the whole shell (wifi passwords, BT PINs...)
    PromptWindow {}

    // TEST: open the prompt 3 s after start (remove later)
    Timer
    {
        interval: 3000
        running: true
        onTriggered: Prompt.ask("TEST // 試験", "TYPE ANYTHING AND PRESS ENTER", true,
                                (text) => console.log("typed:", text))
    }
}

