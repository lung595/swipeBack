#!/bin/sh
# Every test of the plugin: the recorded libinput lines through core/Swipe.js, the styles' knobs, then the
# settings page's table, search and report, the finger height reader, then the blur of ui/Stage.qml
# and ui/Plain.qml offscreen (tests/qml). Run from anywhere: sh tests/run.sh
here="$(cd "$(dirname "$0")" && pwd)"
failed=0
for t in "$here"/*.test.js; do
    gjs "$t" || failed=1
done
python3 -I "$here/fingers.test.py" || failed=1
# Against the stand-ins of tests/qml/imports, without DMS; any line that is not a print() line
# (a warning, a TypeError) fails it too. Fedora keeps Qt 6's qml out of PATH
qml=$(command -v qml-qt6 || command -v qml6 || command -v /usr/lib64/qt6/bin/qml || true)
if [ -z "$qml" ]; then
    echo "no Qt 6 qml tool (qml-qt6): tests/qml skipped"
else
    for t in "$here"/qml/*.test.qml; do
        out=$(QT_QPA_PLATFORM=offscreen QT_FORCE_STDERR_LOGGING=1 QT_LOGGING_RULES='qml.debug=true;js.debug=true' timeout 60 "$qml" -I "$here/qml/imports" "$t" 2>&1) || failed=1
        printf '%s\n' "$out" | sed 's/^qml: //'
        if printf '%s\n' "$out" | grep -qv '^qml: '; then
            echo "✗ ${t##*/}: the engine printed the lines above" >&2
            failed=1
        fi
    done
fi
exit "$failed"
