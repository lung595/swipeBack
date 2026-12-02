#!/usr/bin/env python3
# How high two fingers are on the touchpad: libinput's two-finger scroll locks to one axis and
# drops the up-and-down wiggle of a sideways swipe, so this reads the touchpad's own events
# beside it, never grabbing them. Prints "y <mm>" (the two fingers' mean height, + down) while
# exactly two are on and they moved, then "up" once they are not. As two come down it first prints
# "at <0..1>", where across the touchpad they are, 0 its left edge, for the edge-only swipe.
#   fingers.py /dev/input/eventN
import fcntl, os, struct, sys

EV_SYN, EV_ABS, SYN_REPORT = 0, 3, 0
ABS_MT_SLOT, ABS_MT_POSITION_X, ABS_MT_POSITION_Y, ABS_MT_TRACKING_ID = 0x2F, 0x35, 0x36, 0x39
EVENT = struct.Struct("llHHi")
# EVIOCGABS(code): struct input_absinfo { value, minimum, maximum, fuzz, flat, resolution }
EVIOCGABS = 0x80184540


def follow(events, resolution, across=None):
    """The lines to print for (kind, code, value) events, one after another; across is the
    touchpad's (minimum, maximum) x, for the "at" line"""
    slot, down, xs, ys, last = 0, set(), {}, {}, None
    for kind, code, value in events:
        if kind == EV_ABS:
            if code == ABS_MT_SLOT:
                slot = value
            elif code == ABS_MT_TRACKING_ID:
                if value < 0:
                    down.discard(slot)
                    ys.pop(slot, None)
                    xs.pop(slot, None)
                else:
                    down.add(slot)
            elif code == ABS_MT_POSITION_Y:
                ys[slot] = value
            elif code == ABS_MT_POSITION_X:
                xs[slot] = value
        elif kind == EV_SYN and code == SYN_REPORT:
            heights = [ys[s] for s in down if s in ys]
            if len(heights) == 2:
                y = sum(heights) / 2 / resolution
                xs_down = [xs[s] for s in down if s in xs]
                if last is None and across and len(xs_down) == 2 and across[1] > across[0]:
                    yield f"at {(sum(xs_down) / 2 - across[0]) / (across[1] - across[0]):.2f}"
                # A tenth of a millimetre is below what the bubble can show
                if last is None or abs(y - last) >= 0.1:
                    last = y
                    yield f"y {y:.1f}"
            elif last is not None:
                last = None
                yield "up"


def read(fd):
    while data := os.read(fd, EVENT.size * 64):
        for _, _, kind, code, value in EVENT.iter_unpack(data):
            yield kind, code, value


if __name__ == "__main__":
    fd = os.open(sys.argv[1], os.O_RDONLY)
    resolution = struct.unpack("6i", fcntl.ioctl(fd, EVIOCGABS + ABS_MT_POSITION_Y, bytes(24)))[5] or 1
    x = struct.unpack("6i", fcntl.ioctl(fd, EVIOCGABS + ABS_MT_POSITION_X, bytes(24)))
    for line in follow(read(fd), resolution, (x[1], x[2])):
        print(line, flush=True)
