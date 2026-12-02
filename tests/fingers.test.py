# scripts/fingers.py on made-up touchpad events: two fingers' mean height in mm, "up" after.
# Run: python3 -I tests/fingers.test.py (or sh tests/run.sh)
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "scripts"))
from fingers import follow, EV_ABS, EV_SYN, ABS_MT_SLOT, ABS_MT_POSITION_X, ABS_MT_POSITION_Y, ABS_MT_TRACKING_ID

SYN = (EV_SYN, 0, 0)
def touch(slot, track, y):
    return [(EV_ABS, ABS_MT_SLOT, slot), (EV_ABS, ABS_MT_TRACKING_ID, track), (EV_ABS, ABS_MT_POSITION_Y, y)]
def move(slot, y):
    return [(EV_ABS, ABS_MT_SLOT, slot), (EV_ABS, ABS_MT_POSITION_Y, y)]
def lift(slot):
    return [(EV_ABS, ABS_MT_SLOT, slot), (EV_ABS, ABS_MT_TRACKING_ID, -1)]

events = (touch(0, 7, 480) + [SYN]          # one finger: nothing
          + touch(1, 8, 520) + [SYN]        # two: 500 units at 24/mm
          + move(0, 481) + [SYN]            # 0.02 mm: too small to say
          + move(0, 530) + move(1, 530) + [SYN]
          + lift(1) + [SYN]                 # one left: up
          + lift(0) + [SYN])
got = list(follow(events, 24))
expected = ["y 20.8", "y 22.1", "up"]
assert got == expected, got

# Where across the pad two fingers came down (x 0..1000): told once, before their first height
def touch_at(slot, track, x, y):
    return [(EV_ABS, ABS_MT_SLOT, slot), (EV_ABS, ABS_MT_TRACKING_ID, track), (EV_ABS, ABS_MT_POSITION_X, x), (EV_ABS, ABS_MT_POSITION_Y, y)]
events = (touch_at(0, 1, 100, 480) + touch_at(1, 2, 140, 520) + [SYN]
          + move(0, 530) + move(1, 530) + [SYN]
          + lift(0) + lift(1) + [SYN]
          + touch_at(0, 3, 900, 480) + touch_at(1, 4, 920, 480) + [SYN])
got = list(follow(events, 24, (0, 1000)))
expected = ["at 0.12", "y 20.8", "y 22.1", "up", "at 0.91", "y 20.0"]
assert got == expected, got
print("fingers: 2 tests passed")
