pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io
import qs

// Bluetooth pairing agent: BlueZ asks it when pairing needs you (PIN, number, match, allow).
// scripts/bt-agent.py does the D-Bus part; this turns its questions into prompts
// and sends the answers back.
Singleton
{
    property bool ready: false          // agent registered with BlueZ
    property string error: ""           // why it isn't running, if it isn't

    Process
    {
        id: agentProc
        command: ["python3", Quickshell.shellDir + "/scripts/bt-agent.py"]
        running: true
        stdinEnabled: true              // we write the answers to it

        stdout: SplitParser { onRead: (line) => handle(line) }
        stderr: SplitParser { onRead: (line) => console.log("bt-agent:", line) }

        // Stopped (Bluetooth restarted, python missing...): try again in 10 s
        onExited: { ready = false; restartTimer.start() }
    }

    Timer
    {
        id: restartTimer
        interval: 10000
        onTriggered: agentProc.running = true
    }

    // "ok", "ok 123456" or "no"
    function reply(text)
    {
        if (agentProc.running) agentProc.write(text + "\n")
    }

    // "123456" → "123 456"
    function group(n)
    {
        return n && n.length === 6 ? n.slice(0, 3) + " " + n.slice(3) : (n ?? "")
    }

    // One message from the script
    function handle(line)
    {
        let msg
        try { msg = JSON.parse(line) } catch (e) { return }
        const name = (msg.name ?? "DEVICE").toUpperCase()

        switch (msg.type)
        {
        case "ready":
            ready = true
            error = ""
            break

        case "error":
            error = msg.message ?? "unknown error"
            break

        // Type a PIN code (old devices, often 0000 or 1234)
        case "pin":
            Prompt.ask(Labels.title("BLUETOOTH", "pin"), "PIN CODE FOR " + name, false,
                       (text) => reply("ok " + text), () => reply("no"))
            break

        // Type the 6-digit number the DEVICE shows (the Flipper does this)
        case "passkey":
            Prompt.askNumber(Labels.title("BLUETOOTH", "pin"), "TYPE THE NUMBER SHOWN ON " + name,
                             (text) => reply("ok " + text), () => reply("no"))
            break

        // Both sides show a number: do they match? (phones do this)
        case "confirm":
            Prompt.confirm(Labels.title("BLUETOOTH", "confirm"), "DOES " + name + " SHOW THIS NUMBER?", group(msg.passkey),
                           () => reply("ok"), () => reply("no"))
            break

        // Just yes / no
        case "authorize":
            Prompt.confirm(Labels.title("BLUETOOTH", "allow"), "ALLOW " + name + " TO PAIR?", "",
                           () => reply("ok"), () => reply("no"))
            break

        case "service":
            Prompt.confirm(Labels.title("BLUETOOTH", "allow"), "ALLOW " + name + " TO CONNECT?", "",
                           () => reply("ok"), () => reply("no"))
            break

        // WE show a number, you type it on the device (keyboards do this)
        case "display":
            Prompt.info(Labels.title("BLUETOOTH", "display"), "TYPE THIS ON " + name + ", THEN ENTER", group(msg.passkey))
            break

        // The device gave up: close the question without answering
        case "cancel":
            Prompt.hide()
            break
        }
    }
}
