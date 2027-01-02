pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// Night mode like f.lux, through hyprsunset: warmer colors, a darker picture, or both,
// on every screen (Hyprland does it, so even monitors that ignore DDC get dimmed).
//
// Three levels: DAY (normal), SUNSET (from sunset) and BEDTIME (from a set time
// before you wake up, until you wake up). AUTO fades between them; ON holds the
// BEDTIME level; OFF is normal. The values live in Settings; this works out what
// the screen should be at any moment and applies it.
Singleton
{
    id: root

    // Starts hyprsunset if it isn't running (it's a small daemon hyprctl talks to)
    function start()
    {
        lastTemp = -1
        lastGamma = -1
        Quickshell.execDetached(["sh", "-c", "command -v hyprsunset >/dev/null && { pgrep -x hyprsunset >/dev/null || hyprsunset; }"])
        startDelay.restart()
    }

    // hyprsunset needs a moment before it answers
    Timer
    {
        id: startDelay
        interval: 1000
        onTriggered: root.changed()
    }

        // --- Times ---
    readonly property bool hasLocation: Settings.nightLat !== 999 && Settings.nightLon !== 999
    readonly property real wakeHour: parseClock(Settings.nightWake)
    readonly property real bedHour: (wakeHour - Settings.nightBedHours + 24) % 24

    // "07:30" → 7.5 (7 if it can't be read)
    function parseClock(text)
    {
        const m = /^(\d{1,2}):(\d{2})$/.exec(text.trim())
        return m ? (parseInt(m[1]) % 24) + parseInt(m[2]) / 60 : 7
    }

    // 7.5 → "07:30"
    function clock(h)
    {
        if (h < 0) return "--:--"
        const m = Math.round(h * 60)
        return String(Math.floor(m / 60) % 24).padStart(2, "0") + ":" + String(m % 60).padStart(2, "0")
    }

        // --- How much of each level, 0..1 ---
    // Sun: 0 = daylight, 1 = after sunset. Fades are centered on sunset/sunrise.
    function nightAmount(now, s, fade)
    {
        if (s.polar === "night") return 1
        if (s.polar === "day") return 0
        const h = now.getHours() + now.getMinutes() / 60
        const half = fade / 2
        const clamp = x => Math.max(0, Math.min(1, x))
        if (h < 12)
            return clamp((s.rise + half - h) / fade)      // morning: 1 → 0 around sunrise
        return clamp((h - (s.set - half)) / fade)          // evening: 0 → 1 around sunset
    }

    // Bedtime: 1 between bedtime and wake-up, fading in/out around both.
    // Counted in hours since the bedtime fade starts, so it works across midnight.
    function bedAmount(h, fade)
    {
        const length = (wakeHour - bedHour + 24) % 24
        const t = ((h - (bedHour - fade / 2)) % 24 + 24) % 24
        if (t < fade) return t / fade
        if (t < length) return 1
        if (t < length + fade) return 1 - (t - length) / fade
        return 0
    }

    // Sunrise/sunset for a date and place (the classic NOAA almanac method).
    // Returns local hours, or polar "day"/"night" when the sun doesn't rise or set
    // (that happens in northern Sweden).
    function sunTimes(date, lat, lon)
    {
        const rad = Math.PI / 180
        const start = new Date(date.getFullYear(), 0, 0)
        const day = Math.floor((date - start) / 86400000)
        const lngHour = lon / 15
        const offset = -date.getTimezoneOffset() / 60

        function calc(rising)
        {
            const t = day + ((rising ? 6 : 18) - lngHour) / 24
            const M = 0.9856 * t - 3.289
            let L = M + 1.916 * Math.sin(M * rad) + 0.020 * Math.sin(2 * M * rad) + 282.634
            L = (L + 360) % 360
            let RA = Math.atan(0.91764 * Math.tan(L * rad)) / rad
            RA = (RA + 360) % 360
            RA += Math.floor(L / 90) * 90 - Math.floor(RA / 90) * 90
            RA /= 15
            const sinDec = 0.39782 * Math.sin(L * rad)
            const cosDec = Math.cos(Math.asin(sinDec))
            const cosH = (Math.cos(90.833 * rad) - sinDec * Math.sin(lat * rad)) / (cosDec * Math.cos(lat * rad))
            if (cosH > 1) return "night"        // sun stays below the horizon
            if (cosH < -1) return "day"         // sun stays above it
            let H = rising ? 360 - Math.acos(cosH) / rad : Math.acos(cosH) / rad
            H /= 15
            const T = H + RA - 0.06571 * t - 6.622
            return ((T - lngHour + offset) % 24 + 24) % 24
        }

        const rise = calc(true)
        const set = calc(false)
        if (typeof rise === "string") return { rise: -1, set: -1, polar: rise }
        return { rise: rise, set: set, polar: "" }
    }

        // --- The screen at a given moment: { temp, gamma, phase } ---
    // Used for the screen now, and by the day graph for every point of the day
    function levelAt(date)
    {
        const fade = Settings.nightFade / 60
        const h = date.getHours() + date.getMinutes() / 60
        let sunAmt = 0
        let bedAmt = 0

        if (Settings.nightAuto)
        {
            if (hasLocation) sunAmt = nightAmount(date, sunTimes(date, Settings.nightLat, Settings.nightLon), fade)
            bedAmt = bedAmount(h, fade)
        }
        else if (Settings.nightMode)
            bedAmt = 1

        // The filter decides which parts are used: WARM = warmth only, DIM = brightness only
        const warm = Settings.nightStyle === "warm" || Settings.nightStyle === "both"
        const dim = Settings.nightStyle === "dim" || Settings.nightStyle === "both"
        const sunsetT = warm ? Settings.nightSunsetTemp : 6500
        const sunsetG = dim ? Settings.nightSunsetDim : 100
        const bedT = warm ? Settings.nightTemp : 6500
        const bedG = dim ? Settings.nightDim : 100

        // Day → sunset by the sun, then → bedtime by the clock
        let temp = 6500 + (sunsetT - 6500) * sunAmt
        let gamma = 100 + (sunsetG - 100) * sunAmt
        temp += (bedT - temp) * bedAmt
        gamma += (bedG - gamma) * bedAmt

        return {
            temp: Math.round(temp),
            gamma: Math.round(gamma),
            phase: bedAmt > 0.5 ? "bedtime" : sunAmt > 0.5 ? "sunset" : "day"
        }
    }

        // --- Pause (f.lux's "disable for an hour"), not saved ---
    property double pausedUntil: 0
    property bool paused: false

    function pause(hours)
    {
        pausedUntil = Date.now() + hours * 3600000
        changed()
    }

    function resume()
    {
        pausedUntil = 0
        changed()
    }

        // --- Preview: show another time of day on the screens (the graph's ball) ---
    // -1 = off. Dragging the ball sets it; play() runs once round the day, from now back to now.
    property real previewHour: -1
    property bool playing: false
    property real played: 0             // hours played so far; stops at 24
    // Hyprland only manages ~15 color changes a second, so a preview can't drive the
    // real screen smoothly. Instead the real screen goes to normal once when the preview
    // starts, panels/NightPreview.qml draws the effect as a layer on top (smooth, at the
    // monitor's refresh rate), and the real value comes back once when it ends.
    // A slider being held counts as a preview too (of now, with the new value)
    property bool sliding: false
    readonly property bool previewing: previewHour >= 0 || sliding
    onPreviewingChanged: changed()

    // The level the preview shows right now (for the layer and the labels)
    readonly property var previewLevel: previewHour >= 0 ? levelAt(today(previewHour))
        : sliding ? levelAt(new Date())
        : ({ temp: 6500, gamma: 100 })

    // Kelvin → a tint color, 6500 K = white (the usual Tanner Helland approximation)
    function tint(k)
    {
        const rgb = t => {
            const x = t / 100
            const c = v => Math.max(0, Math.min(255, v))
            return [
                x <= 66 ? 255 : c(329.698727446 * Math.pow(x - 60, -0.1332047592)),
                x <= 66 ? c(99.4708025861 * Math.log(x) - 161.1195681661) : c(288.1221695283 * Math.pow(x - 60, -0.0755148492)),
                x >= 66 ? 255 : x <= 19 ? 0 : c(138.5177312231 * Math.log(x - 10) - 305.0447927307)
            ]
        }
        const a = rgb(k), white = rgb(6500)
        return Qt.rgba(Math.min(1, a[0] / white[0]), Math.min(1, a[1] / white[1]), Math.min(1, a[2] / white[2]), 1)
    }

    function play()
    {
        const now = new Date()
        previewHour = now.getHours() + now.getMinutes() / 60
        played = 0
        playing = true
    }

    function stopPreview()
    {
        playing = false
        sliding = false
        previewHour = -1
    }

    // 24 hours in about 12 seconds, then back to now
    Timer
    {
        interval: 40
        running: root.playing
        repeat: true
        onTriggered:
        {
            const step = 24 / 300
            root.played += step
            if (root.played >= 24)
                root.stopPreview()
            else
                root.previewHour = (root.previewHour + step) % 24
        }
    }

    // A Date for an hour of today (7.5 → today 07:30)
    function today(hour)
    {
        const d = new Date()
        d.setHours(0, 0, 0, 0)
        d.setMinutes(Math.round(hour * 60))
        return d
    }

        // --- Applying it ---
    property var current: ({ temp: 6500, gamma: 100, phase: "day" })   // what the screen is at (now, or the preview)
    property var sun: ({ rise: -1, set: -1, polar: "" })               // today's sun, for the status line

    // What hyprsunset was last told (-1 = nothing yet, so the first apply always sends)
    property int lastTemp: -1
    property int lastGamma: -1

    function apply()
    {
        const now = new Date()
        paused = Date.now() < pausedUntil
        if (hasLocation) sun = sunTimes(now, Settings.nightLat, Settings.nightLon)
        // A pause wins over the normal level
        current = paused ? { temp: 6500, gamma: 100, phase: "paused" } : levelAt(now)

        // During a preview the real screen is normal; the layer draws the effect
        const sent = previewing ? { temp: 6500, gamma: 100 } : current

        // Every color change stalls Hyprland for a moment (the cursor freezes), so only
        // send what actually changed. In AUTO most minutes change nothing at all.
        let cmds = []
        if (sent.temp !== lastTemp) cmds.push("hyprctl hyprsunset temperature " + sent.temp)
        if (sent.gamma !== lastGamma) cmds.push("hyprctl hyprsunset gamma " + sent.gamma)
        lastTemp = sent.temp
        lastGamma = sent.gamma
        if (cmds.length > 0) Quickshell.execDetached(["sh", "-c", cmds.join("; ")])
    }

    // Once a minute while something changes over time (AUTO fades, or a pause running out)
    Timer
    {
        interval: 60000
        running: Settings.nightAuto || root.paused
        repeat: true
        onTriggered: root.changed()
    }

        // --- Presets and saved profiles ---
    // A profile is the filter plus both levels: { name, style, sunsetDim, sunsetTemp, bedDim, bedTemp }
    readonly property var presets: [
        { name: "DIM ONLY", style: "dim",  sunsetDim: 85,  sunsetTemp: 6500, bedDim: 60,  bedTemp: 6500 },
        { name: "GENTLE",   style: "both", sunsetDim: 90,  sunsetTemp: 5200, bedDim: 75,  bedTemp: 4200 },
        { name: "CLASSIC",  style: "warm", sunsetDim: 100, sunsetTemp: 3400, bedDim: 100, bedTemp: 2700 },
        { name: "DARKROOM", style: "dim",  sunsetDim: 60,  sunsetTemp: 6500, bedDim: 30,  bedTemp: 6500 }
    ]

    function load(p)
    {
        Settings.nightStyle = p.style
        Settings.nightSunsetDim = p.sunsetDim
        Settings.nightSunsetTemp = p.sunsetTemp
        Settings.nightDim = p.bedDim
        Settings.nightTemp = p.bedTemp
    }

    // True when the current settings are exactly this profile (to light its button)
    function matches(p)
    {
        return Settings.nightStyle === p.style
            && Settings.nightSunsetDim === p.sunsetDim && Settings.nightSunsetTemp === p.sunsetTemp
            && Settings.nightDim === p.bedDim && Settings.nightTemp === p.bedTemp
    }

    // Saves the current settings under a name (same name = replaced)
    function saveProfile(name)
    {
        name = name.trim().toUpperCase()
        if (name === "") return
        const p = {
            name: name, style: Settings.nightStyle,
            sunsetDim: Settings.nightSunsetDim, sunsetTemp: Settings.nightSunsetTemp,
            bedDim: Settings.nightDim, bedTemp: Settings.nightTemp
        }
        Settings.nightProfiles = Settings.nightProfiles.filter(x => x.name !== name).concat([p])
    }

    function deleteProfile(name)
    {
        Settings.nightProfiles = Settings.nightProfiles.filter(x => x.name !== name)
    }

        // --- Finding the location from the IP (optional, one request) ---
    // Sends your IP to ipinfo.io once; it answers "59.33,18.06"
    property bool locating: locateProc.running

    function locate()
    {
        locateProc.running = true
    }

    Process
    {
        id: locateProc
        command: ["curl", "-s", "--max-time", "5", "https://ipinfo.io/loc"]
        stdout: StdioCollector
        {
            onStreamFinished:
            {
                const parts = text.trim().split(",")
                if (parts.length !== 2 || isNaN(parseFloat(parts[0]))) return
                Settings.nightLat = Math.round(parseFloat(parts[0]) * 100) / 100
                Settings.nightLon = Math.round(parseFloat(parts[1]) * 100) / 100
            }
        }
    }

        // --- Apply when a setting changes ---
    // While a slider moves: apply right away, then at most every 100 ms, and once more
    // at the end (Hyprland can't show color changes much faster than that anyway)
    property bool dirty: false

    function changed()
    {
        if (throttle.running)
            dirty = true
        else
        {
            apply()
            throttle.start()
        }
    }

    Timer
    {
        id: throttle
        interval: 100
        onTriggered:
        {
            if (!root.dirty) return
            root.dirty = false
            root.apply()
            start()
        }
    }

    Connections
    {
        target: Settings
        function onNightModeChanged() { root.changed() }
        function onNightAutoChanged() { root.changed() }
        function onNightStyleChanged() { root.changed() }
        function onNightTempChanged() { root.changed() }
        function onNightDimChanged() { root.changed() }
        function onNightSunsetTempChanged() { root.changed() }
        function onNightSunsetDimChanged() { root.changed() }
        function onNightWakeChanged() { root.changed() }
        function onNightBedHoursChanged() { root.changed() }
        function onNightFadeChanged() { root.changed() }
        function onNightLatChanged() { root.changed() }
        function onNightLonChanged() { root.changed() }
    }
}
