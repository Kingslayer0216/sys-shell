pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Calendar events, saved in ~/.local/state/quickshell/by-shell/<id>/events.json
// Only data, nothing visible.
Singleton
{
    // "2026-12-24" → ["CHRISTMAS EVE", "BUY PRESENTS"]
    property var events: ({})

    // Only save once the file is read, so a broken file never gets overwritten
    property bool ready: false

    function key(date)
    {
        return Qt.formatDate(date, "yyyy-MM-dd")
    }

    // Events on a date ([] if none)
    function forDay(date)
    {
        return events[key(date)] ?? []
    }

    function add(date, text)
    {
        const copy = Object.assign({}, events)
        copy[key(date)] = forDay(date).concat([text])
        events = copy
        save()
    }

    function remove(date, index)
    {
        const copy = Object.assign({}, events)
        const list = forDay(date).filter((_, i) => i !== index)
        if (list.length > 0) copy[key(date)] = list
        else delete copy[key(date)]         // no empty days left in the file
        events = copy
        save()
    }

    function save()
    {
        if (!ready)
        {
            console.warn("events: file not read, not saving")
            return
        }
        file.setText(JSON.stringify(events, null, 2))       // 2 = indented, easy to edit by hand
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
        path: Quickshell.statePath("events.json")
        printErrors: false          // no file on the first start, that's fine
        watchChanges: true          // edited in nvim → reload

        onFileChanged: reload()
        onLoaded:
        {
            try
            {
                events = JSON.parse(text())
                ready = true
            }
            catch (e)
            {
                console.warn("events: events.json is broken, fix it by hand")
            }
        }
        onLoadFailed: ready = true  // no file yet: start empty
    }
}