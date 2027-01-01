#!/usr/bin/env python3
# compx-clock.py — sets the clock on the Terra Pro's 8K dongle screen
# Same packet Teevolution's Windows app sends (LCDHandle.LCD_USB_Data_WriteRead, command 0x10)
#
#   python3 compx-clock.py          -> sets the dongle to the PC's local time
#   python3 compx-clock.py --debug  -> also prints the nodes it tries and the raw bytes
#
# Exits 1 when no dongle answers.

import fcntl
import os
import select
import sys
import time
from datetime import datetime

VENDOR = 0x3554
REPORT = 0x0A       # the screen's report ID
SIZE = 40           # report ID + 38 bytes + checksum
SET_TIME = 0x0010
DEBUG = "--debug" in sys.argv


def log(*args):
    if DEBUG:
        print(*args, file=sys.stderr)


# --- Packet ---
# 0A <cmd hi> <cmd lo> <33 bytes data> ... <checksum>
# Checksum = 0x55 minus the sum of all other bytes (same as the battery packet)
def packet(cmd, data):
    body = [REPORT, cmd >> 8, cmd & 0xFF] + list(data)
    body += [0x00] * (SIZE - 1 - len(body))
    return bytes(body + [(0x55 - sum(body)) & 0xFF])


def checksum_ok(reply):
    return len(reply) == SIZE and (0x55 - sum(reply[:-1])) & 0xFF == reply[-1]


# Year (2 bytes, high first), month, day, hour, minute, second, weekday (Sunday = 0)
def time_data(now):
    weekday = (now.weekday() + 1) % 7      # Python: Monday = 0, .NET: Sunday = 0
    return [now.year >> 8, now.year & 0xFF, now.month, now.day,
            now.hour, now.minute, now.second, weekday]


# --- Finding the screen's node ---
# Reads the HID report descriptor and notes which kind (input/output/feature)
# each report ID is, so we know how to send report 0x0A
def report_kinds(desc):
    kinds, rid, i = {}, 0, 0
    while i < len(desc):
        b = desc[i]
        if b == 0xFE:                       # long item, skip
            i += 3 + desc[i + 1]
            continue
        size = (0, 1, 2, 4)[b & 3]
        value = int.from_bytes(desc[i + 1:i + 1 + size], "little")
        tag = b & 0xFC
        if tag == 0x84:
            rid = value
        elif tag in (0x80, 0x90, 0xB0):
            kinds.setdefault(rid, set()).add({0x80: "input", 0x90: "output", 0xB0: "feature"}[tag])
        i += 1 + size
    return kinds


def nodes():
    base = "/sys/class/hidraw"
    for name in sorted(os.listdir(base)):
        dev = os.path.join(base, name, "device")
        try:
            with open(os.path.join(dev, "uevent")) as f:
                info = dict(line.strip().split("=", 1) for line in f if "=" in line)
            with open(os.path.join(dev, "report_descriptor"), "rb") as f:
                desc = f.read()
        except OSError:
            continue
        _bus, vendor, product = info.get("HID_ID", "0:0:0").split(":")
        if int(vendor, 16) != VENDOR:
            continue
        kinds = report_kinds(desc).get(REPORT, set())
        log(f"{name}: {vendor[-4:]}:{product[-4:]} report 0x0A = {sorted(kinds) or 'none'}")
        if kinds:
            yield "/dev/" + name, kinds


# --- Sending ---
def ioc(direction, nr, size):
    return (direction << 30) | (size << 16) | (ord("H") << 8) | nr


def send(path, kinds, pkt):
    try:
        fd = os.open(path, os.O_RDWR | os.O_NONBLOCK)
    except OSError as e:
        log(f"{path}: {e}")
        return None
    try:
        log(f"{path}: -> {pkt.hex(' ')}")
        if "feature" in kinds and "output" not in kinds:
            buf = bytearray(pkt)
            fcntl.ioctl(fd, ioc(3, 0x06, SIZE), buf)            # HIDIOCSFEATURE
            time.sleep(0.05)
            reply = bytearray([REPORT] + [0] * (SIZE - 1))
            fcntl.ioctl(fd, ioc(3, 0x07, SIZE), reply)          # HIDIOCGFEATURE
            log(f"{path}: <- {bytes(reply).hex(' ')}")
            return bytes(reply)
        os.write(fd, pkt)
        end = time.monotonic() + 1.0
        while (left := end - time.monotonic()) > 0:
            ready, _, _ = select.select([fd], [], [], left)
            if not ready:
                break
            reply = os.read(fd, 64)
            log(f"{path}: <- {reply.hex(' ')}")
            if reply and reply[0] == REPORT:
                return reply
    except OSError as e:
        log(f"{path}: {e}")
    finally:
        os.close(fd)
    return None


def main():
    pkt = packet(SET_TIME, time_data(datetime.now()))
    for path, kinds in nodes():
        # The Windows app tries up to 5 times until the checksum matches
        for attempt in range(5):
            reply = send(path, kinds, pkt)
            if reply and checksum_ok(reply):
                print("clock set")
                return 0
            if reply:
                log(f"{path}: answer with a bad checksum, retrying")
    return 1


if __name__ == "__main__":
    sys.exit(main())
