#!/usr/bin/env python3
# A virtual mouse that only ever presses its side buttons: "back" or "forward" on stdin is
# one click of BTN_SIDE or BTN_EXTRA, which the compositor hands to what is under the
# pointer, as a real mouse's. "key back" or "key forward" types Alt+Left or Alt+Right
# instead, for apps that ignore the side buttons: that goes to the focused window.
# "at <x> <y>" first puts the pointer there, x and y 0 to 1 across every screen together (the
# compositor maps an absolute pointer to all of them): a touch never moves the pointer, so the
# click of a swipe from the screen's edge would go to whatever the mouse was left over.
# Lives as long as its stdin; needs write access to /dev/uinput.
import fcntl, os, struct, sys, time

EV_SYN, EV_KEY, EV_REL, EV_ABS = 0, 1, 2, 3
BTN_LEFT, BTN_SIDE, BTN_EXTRA = 0x110, 0x113, 0x114
KEY_LEFTALT, KEY_LEFT, KEY_RIGHT = 56, 105, 106
UI_SET_EVBIT, UI_SET_KEYBIT, UI_SET_RELBIT = 0x40045564, 0x40045565, 0x40045566
UI_SET_ABSBIT, UI_ABS_SETUP = 0x40045567, 0x401c5504
UI_DEV_SETUP, UI_DEV_CREATE = 0x405c5503, 0x5501
# The absolute pointer's range, on each axis
SPAN = 65535
PRESSES = {"back": [BTN_SIDE], "forward": [BTN_EXTRA],
           "key back": [KEY_LEFTALT, KEY_LEFT], "key forward": [KEY_LEFTALT, KEY_RIGHT]}

fd = os.open("/dev/uinput", os.O_WRONLY)
for ev in (EV_KEY, EV_REL):
    fcntl.ioctl(fd, UI_SET_EVBIT, ev)
# A left button and both axes, or libinput does not take it for a mouse
for key in (BTN_LEFT, BTN_SIDE, BTN_EXTRA, KEY_LEFTALT, KEY_LEFT, KEY_RIGHT):
    fcntl.ioctl(fd, UI_SET_KEYBIT, key)
for axis in (0, 1):
    fcntl.ioctl(fd, UI_SET_RELBIT, axis)
# struct uinput_setup: bus (virtual), vendor, product, version, name, ff_effects_max
fcntl.ioctl(fd, UI_DEV_SETUP, struct.pack("HHHH80sI", 0x06, 0x1d6b, 0x5b, 1, b"swipeBack side buttons", 0))
fcntl.ioctl(fd, UI_DEV_CREATE)

# A second device: one that both moves relatively and absolutely confuses libinput.
# A left button and no BTN_TOUCH, or it is taken for a touchscreen, not a pointer.
pointer = os.open("/dev/uinput", os.O_WRONLY)
for ev in (EV_KEY, EV_ABS):
    fcntl.ioctl(pointer, UI_SET_EVBIT, ev)
fcntl.ioctl(pointer, UI_SET_KEYBIT, BTN_LEFT)
for axis in (0, 1):
    fcntl.ioctl(pointer, UI_SET_ABSBIT, axis)
    # struct uinput_abs_setup: code, then input_absinfo { value, min, max, fuzz, flat, resolution }
    fcntl.ioctl(pointer, UI_ABS_SETUP, struct.pack("H2x6i", axis, 0, 0, SPAN, 0, 0, 0))
fcntl.ioctl(pointer, UI_DEV_SETUP, struct.pack("HHHH80sI", 0x06, 0x1d6b, 0x5c, 1, b"swipeBack pointer", 0))
fcntl.ioctl(pointer, UI_DEV_CREATE)


def emit(kind, code, value, to=fd):
    os.write(to, struct.pack("llHHi", 0, 0, kind, code, value))


def place(words):
    """The pointer's place from "at <x> <y>", in its range, or None"""
    if len(words) != 3:
        return None
    try:
        x, y = float(words[1]), float(words[2])
    except ValueError:
        return None
    if not (0 <= x <= 1 and 0 <= y <= 1):
        return None
    return round(x * SPAN), round(y * SPAN)


for line in sys.stdin:
    words = line.split()
    if words[:1] == ["at"]:
        at = place(words)
        if at is not None:
            emit(EV_ABS, 0, at[0], pointer)
            emit(EV_ABS, 1, at[1], pointer)
            emit(EV_SYN, 0, 0, pointer)
            # Two devices, read one after the other: the move lands before the click
            time.sleep(0.02)
        continue
    keys = PRESSES.get(line.strip())
    if keys is None:
        continue
    # Down in order, up in reverse: Alt is held around the arrow
    for key in keys:
        emit(EV_KEY, key, 1)
        emit(EV_SYN, 0, 0)
    time.sleep(0.02)
    for key in reversed(keys):
        emit(EV_KEY, key, 0)
        emit(EV_SYN, 0, 0)
