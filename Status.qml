import QtQuick
import Quickshell
import Quickshell.Services.Pipewire

Row
{
    spacing: Theme.unit * 2
    PwObjectTracker
    {
        id: pwTracker
        objects: [Pipewire.defaultAudioSink]
    }
    Text
    {
        text: "VOL " + Math.round((Pipewire.defaultAudioSink?.audio?.volume ?? 0) * 100) + "%"
        color: Theme.dim
        font.family: Theme.font
        font.pixelSize: Theme.fontSize
    }
}