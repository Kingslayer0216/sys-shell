import QtQuick
import Quickshell
import qs.bar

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
}
