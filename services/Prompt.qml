pragma Singleton
import QtQuick
import Quickshell

// Asks the user to type something: a wifi password, a BT PIN, ...
// Anyone can call it, for example:
//   Prompt.ask("WIFI // 暗号", "PASSWORD FOR TELE2", true, (text) => { ... })
// PromptWindow shows it. Enter sends the text to the callback, Escape cancels.
Singleton
{
    property bool open: false
    property string title: ""           // e.g. "WIFI // 暗号"
    property string label: ""           // e.g. "PASSWORD FOR TELE2_12E895"
    property bool secret: false         // true = show *** instead of the letters
    property var callback: null         // the function that gets the typed text

    function ask(newTitle, newLabel, isSecret, newCallback)
    {
        title = newTitle
        label = newLabel
        secret = isSecret
        callback = newCallback
        open = true
    }

    // Enter / OK: close first, then hand the text over
    function accept(text)
    {
        const cb = callback
        close()
        if (cb) cb(text)
    }

    // Escape / CANCEL / click outside: close without sending anything
    function close()
    {
        open = false
        callback = null
    }
}