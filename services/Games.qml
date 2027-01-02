pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Game profiles: which games get VRR and which run at a fixed refresh rate.
// The list lives in Settings (settings.json). From it, this writes
// ~/.config/sys-shell/hypr/games.lua with one no_vrr rule per game that needs
// one, then reloads Hyprland. The user's own windowrules.lua is never touched;
// hyprland.lua loads our file at the end (one line, added by hand, see the tab).
Singleton
{
    id: root

        // --- Profiles ---
    // fixed = true → a no_vrr rule (fixed refresh rate, no VRR flicker)
    readonly property var profiles: ({
        vrr:    { name: "VRR",       fixed: false, hint: "SDR + VRR. Cap a bit under the max (230 on 240 Hz), stay above ~60 FPS." },
        hdrvrr: { name: "HDR + VRR", fixed: false, hint: "Only for games that hold high, steady FPS. Test dark scenes for flicker." },
        hdr:    { name: "HDR",       fixed: true,  hint: "HDR, fixed refresh. Cap at 240, 120, 80 or 60. Steam: PROTON_ENABLE_WAYLAND=1 DXVK_HDR=1 %command%" },
        fixed:  { name: "FIXED",     fixed: true,  hint: "SDR, fixed refresh. For heavy games that dip toward the VRR floor. Cap at 240, 120, 80 or 60." }
    })
    readonly property var profileOrder: ["vrr", "hdrvrr", "hdr", "fixed"]

        // --- The list: [{ cls, name, profile }] ---
    function add(cls, name)
    {
        if (Settings.games.some(g => g.cls === cls)) return
        Settings.games = Settings.games.concat([{ cls: cls, name: name || cls, profile: "vrr" }])
        write()
    }

    function setProfile(cls, profile)
    {
        Settings.games = Settings.games.map(g => g.cls === cls ? Object.assign({}, g, { profile: profile }) : g)
        write()
    }

    function remove(cls)
    {
        Settings.games = Settings.games.filter(g => g.cls !== cls)
        write()
    }

        // --- Writing games.lua ---
    readonly property string dir: Settings.dir + "/hypr"

    // steam_app_123 → ^(steam_app_123)$, with regex characters escaped
    function pattern(cls)
    {
        return "^(" + cls.replace(/[.*+?^${}()|[\]\\]/g, "\\$&") + ")$"
    }

    function write()
    {
        let lines = [
            "-- Written by sys-shell (services/Games.qml). Don't edit by hand:",
            "-- Settings → GAMES rewrites this file on every change.",
            ""
        ]
        for (const g of Settings.games)
        {
            if (!profiles[g.profile]?.fixed) continue
            lines.push("-- " + g.name + " (" + profiles[g.profile].name + ")")
            lines.push("hl.window_rule({")
            lines.push("    name   = \"sys-shell-game-" + g.cls.replace(/[^A-Za-z0-9_-]/g, "-") + "\",")
            // [[...]] is a Lua string without escapes, so the regex goes in as is
            lines.push("    match  = { class = [[" + pattern(g.cls) + "]] },")
            lines.push("    no_vrr = true,")
            lines.push("})")
            lines.push("")
        }
        gamesFile.setText(lines.join("\n"))
    }

    Process
    {
        command: ["mkdir", "-p", root.dir]
        running: true
    }

    FileView
    {
        id: gamesFile
        path: root.dir + "/games.lua"
        printErrors: false
        onSaved: Quickshell.execDetached(["hyprctl", "reload"])     // new rules take effect
    }

        // --- Open windows, to add a game without typing its class ---
    // [{ cls, title }], one per class
    property var windows: []

    function scanWindows()
    {
        windowsProc.running = true
    }

    Process
    {
        id: windowsProc
        command: ["hyprctl", "clients", "-j"]
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                try
                {
                    let seen = {}
                    let list = []
                    for (const c of JSON.parse(text))
                    {
                        if (!c.class || c.class in seen) continue
                        seen[c.class] = true
                        list.push({ cls: c.class, title: c.title })
                    }
                    root.windows = list
                }
                catch (e) { root.windows = [] }
            }
        }
    }
}
