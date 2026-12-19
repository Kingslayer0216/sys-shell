pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Io

// GitHub contributions for the last year, via gh (optional: without gh it stays empty).
// Only data, nothing visible.
Singleton
{
    // "2026-12-09" → 2
    property var days: ({})
    property int total: 0
    property int busiest: 0         // most commits on one day, for scaling the colors
    property double lastFetch: 0

    property string query: "query { viewer { contributionsCollection { contributionCalendar {"
                         + " weeks { contributionDays { date contributionCount } } } } } }"
    property string jq: ".data.viewer.contributionsCollection.contributionCalendar"
                      + ".weeks[].contributionDays[] | \"\\(.date) \\(.contributionCount)\""

    // Commits on a date (a Date object)
    function countOn(date)
    {
        return days[Qt.formatDate(date, "yyyy-MM-dd")] ?? 0
    }

    // 0–4, like GitHub's levels, scaled to your busiest day
    function level(count)
    {
        if (count <= 0 || busiest <= 0) return 0
        return Math.min(4, Math.ceil(count / busiest * 4))
    }

    // Called when the calendar opens. At most once every 10 minutes.
    function refresh()
    {
        if (proc.running || Date.now() - lastFetch < 10 * 60000) return
        proc.running = true
    }

    Process
    {
        id: proc
        // "$@" = the arguments after "sh": no quoting mess, and no warning if gh is missing
        command: ["sh", "-c", "command -v gh >/dev/null && exec gh \"$@\"", "sh",
                  "api", "graphql", "-f", "query=" + query, "--jq", jq]

        stdout: StdioCollector
        {
            onStreamFinished:
            {
                let copy = {}
                let sum = 0
                let most = 0
                for (const line of text.trim().split("\n"))
                {
                    const parts = line.split(" ")
                    if (parts.length !== 2) continue
                    const count = parseInt(parts[1])
                    copy[parts[0]] = count
                    sum += count
                    most = Math.max(most, count)
                }
                days = copy
                total = sum
                busiest = most
                lastFetch = Date.now()
            }
        }
    }
}
