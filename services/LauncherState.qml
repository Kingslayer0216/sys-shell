pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Launcher memory: favorites, how often each app was launched, and the last mode.
// Saved in ~/.local/state/quickshell/by-shell/<id>/launcher.json. Only data, nothing visible.
Singleton
{
    property var favorites: []          // app ids, e.g. "steam" or "zen"
    property var launches: ({})         // app id → times launched
    property string mode: "list"        // "search", "list" or "grid"

    // Only save once the file is read, so a broken file never gets overwritten
    property bool ready: false

    function isFavorite(id)
    {
        return favorites.includes(id)
    }

    function toggleFavorite(id)
    {
        favorites = isFavorite(id) ? favorites.filter(f => f !== id) : favorites.concat([id])
        save()
    }

    function countOf(id)
    {
        return launches[id] ?? 0
    }

    function recordLaunch(id)
    {
        const copy = Object.assign({}, launches)
        copy[id] = countOf(id) + 1
        launches = copy
        save()
    }

    function setMode(newMode)
    {
        mode = newMode
        save()
    }

    function save()
    {
        if (!ready)
        {
            console.warn("launcher: state file not read, not saving")
            return
        }
        file.setText(JSON.stringify({ favorites: favorites, launches: launches, mode: mode }, null, 2))
    }

    // The state folder may not exist on the first start
    Process
    {
        command: ["mkdir", "-p", Quickshell.stateDir]
        running: true
    }

    FileView
    {
        id: file
        path: Quickshell.statePath("launcher.json")
        printErrors: false          // no file on the first start, that's fine

        onLoaded:
        {
            try
            {
                const saved = JSON.parse(text())
                favorites = saved.favorites ?? []
                launches = saved.launches ?? {}
                mode = saved.mode ?? "list"
                ready = true
            }
            catch (e)
            {
                console.warn("launcher: launcher.json is broken, fix it by hand")
            }
        }
        onLoadFailed: ready = true  // no file yet: start empty
    }
}
