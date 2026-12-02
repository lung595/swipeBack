#!/usr/bin/env python3
# A virtual mouse that only ever presses its side buttons: "back" or "forward" on stdin is
# one click of BTN_SIDE or BTN_EXTRA, which the compositor hands to what is under the
# pointer, as a real mouse's. "key back" or "key forward" types Alt+Left or Alt+Right
# instead, for apps that ignore the side buttons: that goes to the focused window.
# Lives as long as its stdin; needs write access to /dev/uinput.
import fcntl, os, struct, sys, time

EV_SYN, EV_KEY, EV_REL = 0, 1, 2
BTN_LEFT, BTN_SIDE, BTN_EXTRA = 0x110, 0x113, 0x114
KEY_LEFTALT, KEY_LEFT, KEY_RIGHT = 56, 105, 106
UI_SET_EVBIT, UI_SET_KEYBIT, UI_SET_RELBIT = 0x40045564, 0x40045565, 0x40045566
UI_DEV_SETUP, UI_DEV_CREATE = 0x405c5503, 0x5501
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


def emit(kind, code, value):
    os.write(fd, struct.pack("llHHi", 0, 0, kind, code, value))


for line in sys.stdin:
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
