pragma Singleton
import QtQuick
import Quickshell

// Asks the user something; PromptWindow shows it.
//   ask(title, label, secret, callback, cancelCallback)      type text
//   askNumber(title, label, callback, cancelCallback)        type a number (max 6 digits)
//   confirm(title, label, value, callback, cancelCallback)   YES / NO, optionally with a big number
//   info(title, label, value, cancelCallback)                show a big number
// cancelCallback runs on Escape / NO / CANCEL / click outside.
Singleton
{
    property bool open: false
    property string mode: "text"        // "text", "number", "confirm" or "info"
    property string title: ""
    property string label: ""
    property string value: ""           // big number (confirm / info)
    property bool secret: false         // show *** instead of the letters
    property var callback: null
    property var cancelCallback: null

    function show(newMode, newTitle, newLabel, newValue, isSecret, newCallback, newCancelCallback)
    {
        // A new question replaces an old one: the old asker gets a cancel
        if (open) cancel()
        mode = newMode
        title = newTitle
        label = newLabel
        value = newValue
        secret = isSecret
        callback = newCallback ?? null
        cancelCallback = newCancelCallback ?? null
        open = true
    }

    function ask(t, l, isSecret, cb, cancelCb) { show("text",    t, l, "", isSecret, cb, cancelCb) }
    function askNumber(t, l, cb, cancelCb)     { show("number",  t, l, "", false,    cb, cancelCb) }
    function confirm(t, l, v, cb, cancelCb)    { show("confirm", t, l, v,  false,    cb, cancelCb) }
    function info(t, l, v, cancelCb)           { show("info",    t, l, v,  false,    null, cancelCb) }

    // Enter / OK / YES
    function accept(text)
    {
        const cb = callback
        hide()
        if (cb) cb(text)
    }

    // Escape / CANCEL / NO / click outside
    function cancel()
    {
        const cb = cancelCallback
        hide()
        if (cb) cb()
    }

    // Close without telling anyone (e.g. the device gave up)
    function hide()
    {
        open = false
        callback = null
        cancelCallback = null
    }
}
