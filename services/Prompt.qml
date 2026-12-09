pragma Singleton
import QtQuick
import Quickshell

// Asks the user something. PromptWindow shows it. Four kinds:
//
//   Prompt.ask(title, label, secret, callback, cancelCallback)       type text (wifi password, PIN)
//   Prompt.askNumber(title, label, callback, cancelCallback)         type a number (BT passkey)
//   Prompt.confirm(title, label, value, callback, cancelCallback)    YES / NO, optionally with a big number
//   Prompt.info(title, label, value, cancelCallback)                 just show a big number (CLOSE)
//
// callback gets the typed text (or "" for confirm). cancelCallback runs on Escape / NO / CANCEL /
// click outside, so whoever asked always gets an answer.
Singleton
{
    property bool open: false
    property string mode: "text"        // "text", "number", "confirm" or "info"
    property string title: ""           // e.g. "WIFI // 暗号"
    property string label: ""           // e.g. "PASSWORD FOR TELE2_12E895"
    property string value: ""           // big number in the box (confirm / info), e.g. "123 456"
    property bool secret: false         // true = show *** instead of the letters
    property var callback: null         // gets the answer
    property var cancelCallback: null   // runs if the user cancels

    function show(newMode, newTitle, newLabel, newValue, isSecret, newCallback, newCancelCallback)
    {
        // A new question replaces an old one: the old asker gets a "cancel"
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

    // Enter / OK / YES: close first, then hand the answer over
    function accept(text)
    {
        const cb = callback
        hide()
        if (cb) cb(text)
    }

    // Escape / CANCEL / NO / click outside: close, and tell the asker
    function cancel()
    {
        const cb = cancelCallback
        hide()
        if (cb) cb()
    }

    // Just close, nobody is told (e.g. the device itself gave up)
    function hide()
    {
        open = false
        callback = null
        cancelCallback = null
    }

    // Old name from the first version, still works
    function close() { cancel() }
}
