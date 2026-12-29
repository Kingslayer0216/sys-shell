pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Mpris

// The music or video player to show (Spotify, the browser, mpv...).
// The one playing right now, else the first player there is. Only data.
Singleton
{
    readonly property var players: Mpris.players.values
    readonly property var player: players.find(p => p.isPlaying) ?? players[0] ?? null

    readonly property bool playing: player?.isPlaying ?? false
    readonly property string title: player?.trackTitle ?? ""
    readonly property string artist: player?.trackArtist ?? ""
    // "Artist — Song", or just the song if there's no artist (most videos)
    readonly property string text: artist !== "" ? artist + " — " + title : title
    readonly property real position: player?.position ?? 0      // seconds
    readonly property real length: player?.length ?? 0          // seconds
    readonly property string artUrl: player?.trackArtUrl ?? ""
    readonly property string playerName: (player?.identity ?? "").toUpperCase()

    // 83 → "01:23", unknown → "--:--"
    function time(seconds)
    {
        if (!(seconds > 0)) return "--:--"
        const m = Math.floor(seconds / 60)
        const s = Math.floor(seconds % 60)
        return String(m).padStart(2, "0") + ":" + String(s).padStart(2, "0")
    }

    function toggle()
    {
        if (player?.canTogglePlaying) player.togglePlaying()
    }
    function next()
    {
        if (player?.canGoNext) player.next()
    }
    function previous()
    {
        if (player?.canGoPrevious) player.previous()
    }
}