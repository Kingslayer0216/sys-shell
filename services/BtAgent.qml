pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// The shell's Bluetooth pairing agent.
// BlueZ asks it whenever pairing needs you: a PIN, the number a device shows,
// "do these numbers match?", or "allow this device?".
// The D-Bus work happens in scripts/bt-agent.py; this file turns its questions into prompts
// and sends your answers back. Only data in here, nothing visible.
Singleton
{
    property bool ready: false          // agent registered with BlueZ
    property string error: ""           // why it isn't running, if it isn't

    Process
    {
        id: agentProc
        command: ["python3", Quickshell.shellDir + "/scripts/bt-agent.py"]
        running: true
        stdinEnabled: true              // so we can WRITE answers to it

        // Its messages arrive one line at a time, while it keeps running
        stdout: SplitParser { onRead: (line) => handle(line) }
        stderr: SplitParser { onRead: (line) => console.log("bt-agent:", line) }

        // If it stops (Bluetooth restarted, python missing...), try again in 10 s
        onExited: { ready = false; restartTimer.start() }
    }

    Timer
    {
        id: restartTimer
        interval: 10000
        onTriggered: agentProc.running = true
    }

    // Send an answer to the script: "ok", "ok 123456" or "no"
    function reply(text)
    {
        if (agentProc.running) agentProc.write(text + "\n")
    }

    // "123456" → "123 456" (easier to compare at a glance)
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
            Prompt.ask("BLUETOOTH // 暗証", "PIN CODE FOR " + name, false,
                       (text) => reply("ok " + text), () => reply("no"))
            break

        // Type the 6-digit number the DEVICE shows (the Flipper does this)
        case "passkey":
            Prompt.askNumber("BLUETOOTH // 暗証", "TYPE THE NUMBER SHOWN ON " + name,
                             (text) => reply("ok " + text), () => reply("no"))
            break

        // Both sides show a number: do they match? (phones do this)
        case "confirm":
            Prompt.confirm("BLUETOOTH // 照合", "DOES " + name + " SHOW THIS NUMBER?", group(msg.passkey),
                           () => reply("ok"), () => reply("no"))
            break

        // Just yes / no
        case "authorize":
            Prompt.confirm("BLUETOOTH // 許可", "ALLOW " + name + " TO PAIR?", "",
                           () => reply("ok"), () => reply("no"))
            break

        case "service":
            Prompt.confirm("BLUETOOTH // 許可", "ALLOW " + name + " TO CONNECT?", "",
                           () => reply("ok"), () => reply("no"))
            break

        // WE show a number, you type it on the device (keyboards do this)
        case "display":
            Prompt.info("BLUETOOTH // 表示", "TYPE THIS ON " + name + ", THEN ENTER", group(msg.passkey))
            break

        // The device gave up: close the question without answering
        case "cancel":
            Prompt.hide()
            break
        }
    }
}
