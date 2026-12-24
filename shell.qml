import QtQuick
import Quickshell
import qs.bar
import qs.panels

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
    Launcher {}
    LockScreen {}
    NotificationPopups {}
}

