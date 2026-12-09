#!/usr/bin/env python3
"""
sys-shell Bluetooth pairing agent.

When pairing needs YOU (type a PIN, type the number a device shows, check that two
numbers match, or allow a device), BlueZ asks a program called an "agent".
Quickshell doesn't have one yet, so this small script is ours:

    BlueZ  --(D-Bus)------->  this script  --(one JSON line on stdout)-->  the shell (BtAgent.qml)
    BlueZ  <--(D-Bus reply)--  this script  <--("ok 123456" or "no" on stdin)--  the shell

Messages to the shell (one per line):
    {"type": "ready"}                                       agent registered, all good
    {"type": "error", "message": "..."}                     couldn't start (Bluetooth off?)
    {"type": "pin",       "address": ..., "name": ...}      type a PIN code (old devices)
    {"type": "passkey",   "address": ..., "name": ...}      type the 6-digit number the DEVICE shows (Flipper)
    {"type": "confirm",   "address": ..., "name": ..., "passkey": "123456"}   do the numbers match? (phones)
    {"type": "authorize", "address": ..., "name": ...}      allow this device to pair? (yes/no)
    {"type": "service",   "address": ..., "name": ..., "uuid": ...}  allow this device to connect?
    {"type": "display",   "address": ..., "name": ..., "passkey": "123456"}  type THIS on the device (keyboards)
    {"type": "cancel"}                                      the device gave up: close the question

Answers from the shell: "ok" / "ok <text or number>" / "no"

Needs: python-dbus and python-gobject (both in the Arch repos).
"""
import json
import sys

import dbus
import dbus.mainloop.glib
import dbus.service
from gi.repository import GLib

AGENT_PATH = "/org/sysshell/btagent"
CAPABILITY = "KeyboardDisplay"      # we can both show numbers and type them


class Rejected(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Rejected"


class Canceled(dbus.DBusException):
    _dbus_error_name = "org.bluez.Error.Canceled"


def send(**message):
    """One JSON line to the shell. flush=True: send it NOW, not when a buffer fills up."""
    print(json.dumps(message), flush=True)


def device_info(path):
    """'/org/bluez/hci0/dev_AA_BB_CC_DD_EE_FF' -> ('AA:BB:CC:DD:EE:FF', 'Flipper Name')"""
    address = path.split("dev_")[-1].replace("_", ":")
    try:
        props = dbus.Interface(bus.get_object("org.bluez", path), "org.freedesktop.DBus.Properties")
        name = str(props.Get("org.bluez.Device1", "Alias"))
    except dbus.DBusException:
        name = address
    return address, name


class Agent(dbus.service.Object):
    """The methods BlueZ calls. The ones that need an answer are async:
    we keep BlueZ's reply/error functions and call one of them when the shell answers."""

    def __init__(self, bus, path):
        super().__init__(bus, path)
        self.pending = None         # (kind, reply, error) of the question waiting for the user

    def ask(self, kind, device, reply, error, **extra):
        # A new question replaces an old unanswered one
        if self.pending:
            self.pending[2](Canceled("Replaced by a new request"))
        self.pending = (kind, reply, error)
        address, name = device_info(device)
        send(type=kind, address=address, name=name, **extra)

    def answer(self, line):
        """The shell's answer: 'ok', 'ok <value>' or 'no'."""
        if not self.pending:
            return
        kind, reply, error = self.pending
        self.pending = None
        line = line.strip()
        if not line.startswith("ok"):
            error(Rejected("Rejected by user"))
            return
        value = line[2:].strip()
        if kind == "pin":
            reply(dbus.String(value))
        elif kind == "passkey":
            try:
                reply(dbus.UInt32(int(value)))
            except ValueError:
                error(Rejected("Not a number"))
        else:
            reply()

    # --- Questions that need an answer (async) ---

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="s",
                         async_callbacks=("reply", "error"))
    def RequestPinCode(self, device, reply, error):
        self.ask("pin", device, reply, error)

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="u",
                         async_callbacks=("reply", "error"))
    def RequestPasskey(self, device, reply, error):
        self.ask("passkey", device, reply, error)

    @dbus.service.method("org.bluez.Agent1", in_signature="ou", out_signature="",
                         async_callbacks=("reply", "error"))
    def RequestConfirmation(self, device, passkey, reply, error):
        self.ask("confirm", device, reply, error, passkey=f"{int(passkey):06d}")

    @dbus.service.method("org.bluez.Agent1", in_signature="o", out_signature="",
                         async_callbacks=("reply", "error"))
    def RequestAuthorization(self, device, reply, error):
        self.ask("authorize", device, reply, error)

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="",
                         async_callbacks=("reply", "error"))
    def AuthorizeService(self, device, uuid, reply, error):
        self.ask("service", device, reply, error, uuid=str(uuid))

    # --- Things to just show (no answer) ---

    @dbus.service.method("org.bluez.Agent1", in_signature="ouq", out_signature="")
    def DisplayPasskey(self, device, passkey, entered):
        address, name = device_info(device)
        send(type="display", address=address, name=name,
             passkey=f"{int(passkey):06d}", entered=int(entered))

    @dbus.service.method("org.bluez.Agent1", in_signature="os", out_signature="")
    def DisplayPinCode(self, device, pincode):
        address, name = device_info(device)
        send(type="display", address=address, name=name, passkey=str(pincode), entered=0)

    # --- BlueZ stops asking ---

    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Cancel(self):
        if self.pending:
            self.pending[2](Canceled("Canceled by device"))
            self.pending = None
        send(type="cancel")

    @dbus.service.method("org.bluez.Agent1", in_signature="", out_signature="")
    def Release(self):
        pass


# --- Start: register with BlueZ, then wait for questions and answers ---

dbus.mainloop.glib.DBusGMainLoop(set_as_default=True)
bus = dbus.SystemBus()
agent = Agent(bus, AGENT_PATH)
loop = GLib.MainLoop()

try:
    manager = dbus.Interface(bus.get_object("org.bluez", "/org/bluez"), "org.bluez.AgentManager1")
    manager.RegisterAgent(AGENT_PATH, CAPABILITY)
    manager.RequestDefaultAgent(AGENT_PATH)     # ask BlueZ to use OUR agent
except dbus.DBusException as e:
    send(type="error", message=str(e))
    sys.exit(1)

send(type="ready")


def on_stdin(source, condition):
    line = sys.stdin.readline()
    if not line:                # the shell closed the pipe (qs stopped): quit too
        loop.quit()
        return False
    agent.answer(line)
    return True


GLib.io_add_watch(sys.stdin, GLib.IO_IN | GLib.IO_HUP, on_stdin)

try:
    loop.run()
finally:
    try:
        manager.UnregisterAgent(AGENT_PATH)
    except dbus.DBusException:
        pass
