#!/bin/sh
# Every test of the plugin: the recorded libinput lines through core/Swipe.js, the styles' knobs, then the
# settings page's table, search and report, and the finger height reader. Run from anywhere: sh tests/run.sh
here="$(cd "$(dirname "$0")" && pwd)"
failed=0
for t in "$here"/*.test.js; do
    gjs "$t" || failed=1
done
python3 -I "$here/fingers.test.py" || failed=1
exit "$failed"
