#!/usr/bin/env python3
# compx-battery.py — reads the battery of mice on Compx (3554:xxxx) dongles
# Same protocol as the kernel's hid-kysona driver (Kysona, Pulsar, ATK/VXE...)
#
#   python3 compx-battery.py          -> {"name": ..., "percent": 80, "charging": false, "mv": 3950}
#   python3 compx-battery.py --debug  -> also prints every hidraw node it tries and the raw bytes
#
# Prints nothing and exits 1 when no mouse answers (asleep, off, or another brand).

import json
import os
import select
import sys
import time

VENDOR = 0x3554
DEBUG = "--debug" in sys.argv

# --- Protocol ---
# 17 bytes: report 8, command 4 (battery), zeros, checksum.
# Checksum = 0x55 minus the sum of the other bytes -> 0x49 here.
def packet(cmd):
    body = [0x08, cmd] + [0x00] * 14
    return bytes(body + [(0x55 - sum(body)) & 0xFF])

BATTERY = 0x04


def log(*args):
    if DEBUG:
        print(*args, file=sys.stderr)


# --- Finding the dongle ---
# Every hidraw node knows which USB device it belongs to (HID_ID) and what
# reports it speaks (report_descriptor). We want vendor 3554 and a node
# that has report ID 8 (0x85 0x08 in the descriptor).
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
        has8 = b"\x85\x08" in desc
        log(f"{name}: {vendor[-4:]}:{product[-4:]} {info.get('HID_NAME', '?')} report8={has8}")
        if has8:
            yield "/dev/" + name, info.get("HID_NAME", "Compx mouse")


# --- Asking ---
def ask(path, cmd, timeout=1.0):
    try:
        fd = os.open(path, os.O_RDWR | os.O_NONBLOCK)
    except PermissionError:
        log(f"{path}: no permission (run with sudo, or add the udev rule)")
        return None
    except OSError as e:
        log(f"{path}: {e}")
        return None
    try:
        os.write(fd, packet(cmd))
        end = time.monotonic() + timeout
        # The node also sends other reports (buttons, status), so read
        # until we see our own answer: 08 <cmd> ...
        while (left := end - time.monotonic()) > 0:
            ready, _, _ = select.select([fd], [], [], left)
            if not ready:
                break
            data = os.read(fd, 64)
            log(f"{path}: <- {data.hex(' ')}")
            if len(data) >= 10 and data[0] == 0x08 and data[1] == cmd:
                return data
    except OSError as e:
        log(f"{path}: {e}")
    finally:
        os.close(fd)
    return None


def main():
    for path, name in nodes():
        data = ask(path, BATTERY)
        if data is None:
            continue
        percent, charging = data[6], data[7]
        mv = (data[8] << 8) | data[9]
        # An asleep mouse can make the dongle answer with all zeros
        if percent == 0 and mv == 0:
            log(f"{path}: empty answer (mouse asleep?)")
            continue
        print(json.dumps({"name": name, "percent": percent,
                          "charging": bool(charging), "mv": mv}))
        return 0
    return 1


if __name__ == "__main__":
    sys.exit(main())
