pragma Singleton
import QtQuick
import Quickshell
import Quickshell.Services.Notifications

// The shell is the notification server: apps (notify-send, Discord, Steam...) send their
// notifications here. Only data; NotificationPopups shows them.
Singleton
{
    // Notifications on screen right now, newest first
    readonly property var popups: server.trackedNotifications.values.slice().reverse()

    // Do not disturb: drop everything except critical ones (battery low and so on)
    property bool doNotDisturb: false

    NotificationServer
    {
        id: server
        bodySupported: true
        actionsSupported: true          // buttons like "Reply" or "Open"
        imageSupported: true            // profile pictures, album covers

        // A notification nobody tracks is thrown away right after this
        onNotification: (n) =>
        {
            if (doNotDisturb && n.urgency !== NotificationUrgency.Critical) return
            n.tracked = true
        }
    }

    // Icon for a notification: its own image, else the app's icon, else "" (no icon)
    function iconFor(n)
    {
        if (n.image !== "") return n.image
        if (n.appIcon.startsWith("/")) return "file://" + n.appIcon
        if (n.appIcon.includes("://")) return n.appIcon
        return n.appIcon !== "" ? Quickshell.iconPath(n.appIcon, true) : ""
    }
}
