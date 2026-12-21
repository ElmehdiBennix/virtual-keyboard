#!/usr/bin/env python3
"""Report physical keyboard key presses to the virtual keyboard plugin.

Reads accessible /dev/input/event* devices and prints one line per physical
key press or release:

    <linux-keycode> <1|0>

Only EV_KEY events are forwarded. No key names, typed text, device paths, or
other input details are written, and the standard library is the only
dependency. When no input device is readable the script exits quietly.

Copyright: this file is part of Virtual Keyboard, MIT licensed.
"""

import glob
import os
import select
import struct
import sys
import time

EVENT_FORMAT = "@llHHi"
EVENT_SIZE = struct.calcsize(EVENT_FORMAT)
EV_KEY = 1
RESCAN_SECONDS = 2.0


def open_devices(devices):
    for path in sorted(glob.glob("/dev/input/event*")):
        if path in devices.values():
            continue
        try:
            fd = os.open(path, os.O_RDONLY | os.O_NONBLOCK)
        except OSError:
            continue
        devices[fd] = path


def close_device(fd, devices, buffers):
    devices.pop(fd, None)
    buffers.pop(fd, None)
    try:
        os.close(fd)
    except OSError:
        pass


def main():
    devices = {}
    buffers = {}
    last_scan = 0.0

    while True:
        now = time.monotonic()
        if now - last_scan >= RESCAN_SECONDS:
            open_devices(devices)
            last_scan = now

        if not devices:
            time.sleep(1.0)
            continue

        try:
            ready, _, _ = select.select(list(devices), [], [], 1.0)
        except InterruptedError:
            continue
        except OSError:
            time.sleep(0.2)
            continue

        for fd in ready:
            try:
                data = os.read(fd, EVENT_SIZE * 64)
            except BlockingIOError:
                continue
            except OSError:
                close_device(fd, devices, buffers)
                continue
            if not data:
                close_device(fd, devices, buffers)
                continue

            buf = buffers.get(fd, b"") + data
            offset = 0
            while len(buf) - offset >= EVENT_SIZE:
                _, _, event_type, code, value = struct.unpack_from(
                    EVENT_FORMAT, buf, offset
                )
                offset += EVENT_SIZE
                # Linux keyboard keycodes are below 0x100; this also skips
                # mouse button codes (BTN_*). Repeats (value 2) are ignored.
                if event_type == EV_KEY and 0 < code < 0x100 and value in (0, 1):
                    try:
                        sys.stdout.write("%d %d\n" % (code, value))
                        sys.stdout.flush()
                    except BrokenPipeError:
                        return
            buffers[fd] = buf[offset:]


if __name__ == "__main__":
    try:
        main()
    except KeyboardInterrupt:
        pass
