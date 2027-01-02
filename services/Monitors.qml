pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Monitor hardware over DDC/CI (ddcutil): brightness per screen.
// ddcutil is slow (a second or two per scan), so it only scans when asked
// (the MONITORS tab does that when it opens), and writes go one at a time.
Singleton
{
    id: root

        // --- What we know ---
    // Port name → { bus, value, max }   e.g. "DP-1": { bus: 6, value: 70, max: 100 }
    property var displays: ({})
    property bool scanning: scanProc.running
    property bool available: true       // false when ddcutil isn't installed

    function has(name) { return name in displays }
    function value(name) { return displays[name]?.value ?? 0 }
    function max(name) { return displays[name]?.max ?? 100 }

        // --- Scan: find the monitors and read their brightness ---
    // One line per monitor: "<port> <bus> <current> <max>"
    // detect gives the I2C bus and the DRM connector (card1-DP-1 → DP-1),
    // then getvcp 10 (brightness) --brief gives "VCP 10 C <current> <max>"
    Process
    {
        id: scanProc
        command: ["sh", "-c",
            "command -v ddcutil >/dev/null || { echo NODDC; exit; }; " +
            "ddcutil detect 2>/dev/null | " +
            "awk '/I2C bus/ { split($3, p, \"-\"); bus = p[2] } /DRM_connector/ { print bus, $2 }' | " +
            "while read bus conn; do " +
            "  port=${conn#card*-}; " +
            "  set -- $(ddcutil --bus \"$bus\" getvcp 10 --brief 2>/dev/null); " +
            "  [ \"$1\" = VCP ] && echo \"$port $bus $4 $5\"; " +
            "done"]

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                if (text.trim() === "NODDC")
                {
                    root.available = false
                    return
                }
                let found = {}
                for (const line of text.trim().split("\n"))
                {
                    const [port, bus, value, max] = line.split(" ")
                    if (!port || isNaN(parseInt(value))) continue
                    found[port] = { bus: parseInt(bus), value: parseInt(value), max: parseInt(max) || 100 }
                }
                root.displays = found
            }
        }
    }

    function scan()
    {
        if (!scanProc.running) scanProc.running = true
    }

        // --- Set brightness ---
    // A slider sends lots of values; only the newest per monitor gets written,
    // one ddcutil call at a time, so the monitors aren't flooded
    property var pending: ({})

    function setBrightness(name, value)
    {
        if (!has(name)) return
        value = Math.round(Math.max(0, Math.min(max(name), value)))

        // Show the new value right away, don't wait for the monitor
        let copy = Object.assign({}, displays)
        copy[name] = Object.assign({}, copy[name], { value: value })
        displays = copy

        let queue = Object.assign({}, pending)
        queue[name] = value
        pending = queue
        flush()
    }

    function flush()
    {
        if (setProc.running) return
        const name = Object.keys(pending)[0]
        if (name === undefined) return

        const value = pending[name]
        let queue = Object.assign({}, pending)
        delete queue[name]
        pending = queue

        setProc.command = ["ddcutil", "--bus", String(displays[name].bus), "setvcp", "10", String(value)]
        setProc.running = true
    }

    Process
    {
        id: setProc
        onExited: root.flush()      // next one in line, if any
    }
}
