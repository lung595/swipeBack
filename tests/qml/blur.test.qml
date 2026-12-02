import QtQuick
import "../../ui"

// The blur behind a bubble. ui/Stage.qml passes on the style's blurRect only with blur on, while
// something shows, and when the style lists "blur" in handles; otherwise an empty rect and 0.
// ui/Plain.qml (motion reduced) gives its disc only while more than half opaque, and fades out
// when the fingers leave instead of vanishing. Run with sh tests/run.sh.
Item {
    id: t
    width: 400
    height: 300

    readonly property var none: Qt.rect(0, 0, 0, 0)
    property int count: 0
    property int failures: 0
    function check(what, got, want) {
        count++;
        if (JSON.stringify(got) !== JSON.stringify(want)) {
            failures++;
            print("✗ " + what + ": expected " + JSON.stringify(want) + ", got " + JSON.stringify(got));
        }
    }

    Stage {
        id: stage
        source: Qt.resolvedUrl("FakeBubble.qml")
        pluginData: ({ bubbleBlur: true })
    }
    Plain {
        id: plain
        size: 40
    }

    // 150 ms apart, well past Plain's fade (60 ms in the stub Theme)
    readonly property var steps: [() => {
            const b = stage.item;
            check("stage: the style loaded with blur on", [b !== null, b.blur], [true, true]);
            check("stage: nothing shows, nothing blurred", [stage.blurs, stage.blurRect, stage.blurRadius], [false, t.none, 0]);
            b.shown = 1;
            check("stage: shown, blur on, handled: the style's rect", [stage.blurs, stage.blurRect, stage.blurRadius], [true, Qt.rect(10, 20, 40, 40), 20]);
            b.handles = ["fillOpacity"];
            check("stage: a style without blur in handles gets none", [stage.blurs, stage.blurRect, stage.blurRadius], [false, t.none, 0]);
            b.handles = ["fillOpacity", "blur"];
            stage.pluginData = ({ bubbleBlur: false });
            check("stage: blur off, none", [b.blur, stage.blurs, stage.blurRect, stage.blurRadius], [false, false, t.none, 0]);
            stage.pluginData = ({ bubbleBlur: true });
            check("stage: blur back on, the rect again", stage.blurRect, Qt.rect(10, 20, 40, 40));

            check("plain: at rest, hidden and nothing to blur", [plain.opacity, plain.blurRect, plain.blurRadius], [0, t.none, 0]);
            plain.k = 1;
            plain.on = true;
            check("plain: fingers on, opaque, its disc inside the rim", [plain.opacity, plain.blurRect, plain.blurRadius], [1, Qt.rect(plain.x + 1.5, plain.y + 1.5, 37, 37), 18.5]);
            plain.on = false;
            check("plain: fingers off, still there as the fade starts", plain.opacity, 1);
        }, () => {
            check("plain: faded out, nothing to blur", [plain.opacity, plain.busy, plain.blurRect, plain.blurRadius], [0, false, t.none, 0]);
            plain.on = true;
            plain.k = 0.1;
            check("plain: under half opaque, nothing to blur", [plain.opacity > 0, plain.blurRect, plain.blurRadius], [true, t.none, 0]);
        }]
    property int step: 0
    Timer {
        interval: 150
        running: true
        repeat: true
        onTriggered: {
            if (t.step < t.steps.length) {
                t.steps[t.step++]();
                return;
            }
            print(t.failures ? t.failures + " / " + t.count + " failed" : "✓ " + t.count + " tests passed");
            Qt.exit(t.failures ? 1 : 0);
        }
    }
}
