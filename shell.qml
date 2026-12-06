import QtQuick
import Quickshell

ShellRoot
{
    Variants
    {
        model: Quickshell.screens

        Scope
        {
            required property var modelData

            MainBar
            {
                screen: modelData
            }
        }
    }
}
