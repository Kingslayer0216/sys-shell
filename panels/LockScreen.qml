import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Hyprland
import Quickshell.Services.Pam
import qs.components
import qs
import qs.services

// Lock screen, opened with SUPER + L (keybinds.lua sends quickshell:lock).
// Unlocks with your normal login password, checked by PAM (the same check as the login screen).
Scope
{
    id: root
    property string password: ""        // kept only while PAM checks it, then cleared
    property bool checking: false
    property bool failed: false

    GlobalShortcut
    {
        name: "lock"
        description: "Lock the screen"
        onPressed: lock.locked = true
    }
        // LOCK in the power menu, and SUSPEND (locks before it sleeps)
    Connections
    {
        target: Session
        function onLockRequested() { lock.locked = true }
    }

    // Enter in the password field
    function tryUnlock(text)
    {
        if (text === "" || pam.active) return
        password = text
        failed = false
        checking = true
        pam.start()
    }

    PamContext
    {
        id: pam
        // config: "login" by default: the same rules as logging in

        // PAM asks for the password: answer with what was typed
        onPamMessage:
        {
            if (responseRequired) respond(root.password)
        }

        onCompleted: (result) =>
        {
            root.password = ""
            root.checking = false
            if (result === PamResult.Success)
                lock.locked = false
            else
                root.failed = true
        }
    }

    WlSessionLock
    {
        id: lock
        onLockedChanged: root.failed = false     // a fresh lock starts without the old error

        // One of these is made for every screen
        WlSessionLockSurface
        {
            color: Theme.bg

            SystemClock
            {
                id: clock
                precision: SystemClock.Seconds
            }

            Column
            {
                anchors.centerIn: parent
                spacing: Theme.unit * 2

                Text
                {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Labels.title("SYSTEM LOCKED", "lock")
                    color: Theme.warn
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize * 2
                    font.letterSpacing: 4
                }
                Text
                {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Qt.formatDateTime(clock.date, "hh:mm:ss")
                    color: Theme.info
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize * 5
                }

                // --- Password field ---
                Item
                {
                    anchors.horizontalCenter: parent.horizontalCenter
                    width: Theme.unit * 40
                    height: Theme.unit * 4.5

                    CutPanel
                    {
                        anchors.fill: parent
                        fill: Theme.panel
                        stroke: root.failed ? Theme.warn : passwordField.activeFocus ? Theme.info : Theme.line
                    }
                    TextInput
                    {
                        id: passwordField
                        anchors.fill: parent
                        anchors.margins: Theme.unit
                        verticalAlignment: TextInput.AlignVCenter
                        horizontalAlignment: TextInput.AlignHCenter
                        echoMode: TextInput.Password
                        enabled: !root.checking && lock.secure      // only once every screen is covered
                        focus: true
                        color: Theme.text
                        font.family: Theme.font
                        font.pixelSize: Theme.fontSize + 4

                        onAccepted:
                        {
                            root.tryUnlock(text)
                            text = ""
                        }
                        Component.onCompleted: forceActiveFocus()

                        Text
                        {
                            anchors.centerIn: parent
                            visible: passwordField.text === ""
                            text: root.checking ? "CHECKING…" : "PASSWORD"
                            color: Theme.dim
                            font.family: Theme.font
                            font.pixelSize: Theme.fontSize
                        }
                    }
                }

                Text
                {
                    anchors.horizontalCenter: parent.horizontalCenter
                    text: Labels.title("ACCESS DENIED", "denied")
                    visible: root.failed
                    color: Theme.warn
                    font.family: Theme.font
                    font.pixelSize: Theme.fontSize
                    font.letterSpacing: 2
                }
            }
        }
    }
}