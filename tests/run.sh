#!/bin/sh
# Replays the recorded libinput lines of tests/fixtures through core/Swipe.js.
# Run from anywhere: sh tests/run.sh
exec gjs "$(cd "$(dirname "$0")" && pwd)/swipe.test.js"
