import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml): Material 3 Expressive's own indicators,
// turned by the fingers in place of time. The bubble holds the loading indicator's shape,
// which clicks on to the next one at every fifth of the way with a spring's quarter turn; the
// screen's edge is a wavy progress line that fills from the middle out to both ends. Once a
// release would act the shape is an arrow and the wave runs. A release that acts sends a
// pulse out along the edge as the bubble opens into a ring; one that does not winds it back.
Item {
    id: bubble

    anchors.fill: parent

    // How far the fingers went, in reaches (1: the whole of it; it goes on past 1)
    property real t: 0
    // The fingers are on
    property bool live: false
    // It comes in from the right edge, else the left one
    property bool fromRight: false
    // The swipe goes forward, else back: the arrow
    property bool forward: false
    // How the swipe ended: "back", "forward" or "none", set as the fingers leave; "" before
    property string outcome: ""
    // 0.8 small, 1, 1.3 large
    property real sizeScale: 1
    // The colour of what stands out and of what is drawn on it: the theme's accent, its
    // greys or the user's own colour, resolved by ui/Stage.qml
    property color tint: Theme.primary
    property color onTint: Theme.primaryText
    // How thick the lines are, 1 as designed (0.5 to 2.5)
    property real stroke: 1
    // How opaque the fills are, 0.2 to 1 (ui/Stage.qml fades the whole unless handles has it)
    property real fillOpacity: 1
    // The compositor blurs behind the bubble: a fill may want to let it through
    property bool blur: false
    // This style's own knobs (Knobs.js), { key: value }, every key there under ui/Stage.qml
    property var tweaks: ({})
    // No spring, turn or stretch: Plain.qml's fade and fill alone
    property bool reduceMotion: false
    // How far the fingers wandered up (-) or down (+) since the swipe began, -1 to 1
    property real drift: 0
    // A release now would act. Not given, it is the reach alone; SwipeBack.qml knows better
    // (a quick flick acts from a quarter of the reach) and may bind it.
    property bool armed: t >= 1
    // Something of it is on screen: the window stays for it
    readonly property bool shown: live || phase !== 0 || plain.busy
    // The window it needs at its edge: its whole height
    readonly property real stageWidth: Math.ceil(pull + size * 1.7)
    readonly property real stageHeight: 0
    // The knobs this style draws itself, of "fillOpacity" and "blur"; ui/Stage.qml does the
    // others plainly (all of it fades as one, the blur is behind all it draws)
    readonly property var handles: []
    // The round rectangle to blur behind once "blur" is handled here, in this item's own
    // coordinates as drawn (mirrored too, if the style mirrors); no width: none. It never
    // fades: shrink it as the bubble leaves.
    readonly property rect blurRect: Qt.rect(0, 0, 0, 0)
    readonly property real blurRadius: 0

    readonly property color accent: tint
    readonly property color onAccent: onTint
    // It follows the fingers up and down a little: at most this far
    readonly property real sway: drift * size * 0.9
    // Drawn for the left edge and mirrored for the right one: the arrow is told the other way there
    readonly property string glyph: forward !== fromRight ? "arrow_forward" : "arrow_back"

    readonly property real size: Math.round(Theme.buttonHeightM * 0.86 * sizeScale)
    // The way one reach of the fingers is on screen
    readonly property real pull: Theme.buttonHeightM * sizeScale

    // The way gone, kept as the fingers left it while the bubble goes
    property real kept: 0
    readonly property real k: live ? t : kept
    // 0 away, 1 with the fingers, 2 opening (it acted), 3 winding back (it did not)
    property int phase: 0
    readonly property bool bold: phase === 1 ? armed : phase === 2
    // The exit's clock, 0 to 1
    property real u: 0
    // Out of sight behind the edge
    readonly property real away: -size * 0.62
    readonly property real cx: {
        const here = away + (pull - away) * (1 - Math.pow(1 - Math.min(1, k), 2) + (k > 1 ? 0.25 * (1 - 1 / (1 + (k - 1) * 1.5)) : 0));
        return phase === 3 ? here + (away - here) * u * u : here;
    }
    // The loading indicator's shapes, a notch each; the last is the arrow, once it would act
    readonly property var shapes: ["circle", "softBurst", "cookie9", "pentagon", "sunny", "arrow"]
    readonly property int notch: phase === 3 ? 0 : bold ? 5 : Math.min(4, Math.floor(k * 5))
    // The wave's share of the edge, each way from the middle, and its travel
    property real fill: phase === 3 ? 0 : bold ? 1 : Math.min(1, k)
    property real run: 0

    onTChanged: if (live)
        kept = t
    onNotchChanged: {
        if (reduceMotion)
            return;
        turn.retarget(notch);
        if (phase === 1) {
            click.snapTo(notch === 5 ? 1.2 : 1.1);
            click.retarget(1);
        }
    }
    onLiveChanged: {
        open.stop();
        wind.stop();
        if (reduceMotion) {
            phase = 0;
            return;
        }
        if (live) {
            if (phase === 0)
                turn.snapTo(0);
            phase = 1;
            return;
        }
        leave();
    }
    // SwipeBack.qml tells the outcome just after the fingers leave: it may still be to come
    onOutcomeChanged: if (!live && phase === 3)
        leave()

    function leave() {
        open.stop();
        wind.stop();
        u = 0;
        if (outcome === "back" || outcome === "forward") {
            phase = 2;
            open.start();
        } else {
            phase = 3;
            wind.start();
        }
    }

    Behavior on fill {
        enabled: !bubble.live || bubble.bold

        Motion.Spatial {}
    }

    // The shape's place in the row, between two of them while it turns
    SpringMotion {
        id: turn

        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        stiffness: Theme.springPreset("default", Theme.currentAnimationBaseDuration).stiffness
        damping: Theme.springPreset("default", Theme.currentAnimationBaseDuration).damping * 0.7
        positionEpsilon: 0.005
        velocityEpsilon: 0.05
    }

    // The bubble's start at each notch
    SpringMotion {
        id: click

        value: 1
        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        stiffness: Theme.springPreset("fastSpatial", Theme.currentAnimationBaseDuration).stiffness
        damping: Theme.springPreset("fastSpatial", Theme.currentAnimationBaseDuration).damping * 0.6
        positionEpsilon: 0.002
        velocityEpsilon: 0.02
    }

    FrameAnimation {
        running: bubble.phase === 1 && bubble.bold && !Theme.springMotionDisabled
        onTriggered: bubble.run += frameTime * 7
    }

    NumberAnimation {
        id: open

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.5
        easing.type: Easing.OutCubic
        onFinished: bubble.phase = 0
    }

    NumberAnimation {
        id: wind

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.2
        onFinished: bubble.phase = 0
    }

    // The wave along the edge, from the middle out: `share` of each half, its height `swell`,
    // and the pulse a release sends out, `front` of the way to the ends
    function wave(share, swell, travel, front) {
        const mid = height / 2 + sway, far = share * (height / 2 + Math.abs(sway)), points = [];
        if (far < 2)
            return points;
        const step = 3, length = 34 * sizeScale;
        for (let y = -far; y <= far; y += step) {
            const end = Math.min(1, (far - Math.abs(y)) / 20);
            const pulse = front > 0 ? 7 * sizeScale * (1 - front) * Math.exp(-Math.pow((Math.abs(y) - front * far) / 46, 2)) : 0;
            points.push(Qt.point(line.x0 + (swell * end + pulse) * Math.sin(2 * Math.PI * y / length - travel * Math.sign(y || 1)), mid + y));
        }
        return points;
    }

    Item {
        id: stage

        anchors.fill: parent
        visible: bubble.shown
        transform: Scale {
            origin.x: stage.width / 2
            xScale: bubble.fromRight ? -1 : 1
        }

        Plain {
            id: plain

            visible: bubble.reduceMotion
            k: bubble.k
            on: bubble.live && bubble.reduceMotion
            hot: bubble.live ? bubble.armed : bubble.outcome === "back" || bubble.outcome === "forward"
            glyph: bubble.glyph
            size: bubble.size
            accent: bubble.accent
            onAccent: bubble.onAccent
        }

        // The track the wave fills, the whole edge
        Rectangle {
            visible: !bubble.reduceMotion
            x: line.x0 - 1
            width: 2
            height: stage.height
            color: Theme.outlineVariant
            opacity: bubble.phase === 1 ? Math.min(0.6, bubble.k * 3) : 0.6 * (1 - bubble.u)
        }

        Shape {
            id: line

            readonly property real x0: 6 * bubble.sizeScale
            // Calm at first, higher with the way gone, highest once it would act
            readonly property real swell: (bubble.bold ? 4.5 : 1 + 2 * Math.min(1, bubble.k)) * bubble.sizeScale * (bubble.phase === 2 ? 1 - bubble.u : 1)

            anchors.fill: parent
            visible: !bubble.reduceMotion
            opacity: bubble.phase === 2 ? 1 - bubble.u * bubble.u : 1
            preferredRendererType: Shape.CurveRenderer

            ShapePath {
                fillColor: "transparent"
                strokeColor: bubble.accent
                strokeWidth: (bubble.bold ? 4 : 3) * bubble.sizeScale
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: bubble.shown && !bubble.reduceMotion ? bubble.wave(bubble.fill, line.swell, bubble.k * 9 + bubble.run, bubble.phase === 2 ? bubble.u : 0) : []
                }
            }
        }

        Item {
            id: body

            x: bubble.cx - width / 2
            y: stage.height / 2 - height / 2 + bubble.sway
            width: bubble.size
            height: width
            visible: !bubble.reduceMotion
            scale: click.value * (bubble.phase === 3 ? 1 - 0.3 * bubble.u : 1)
            opacity: bubble.phase === 3 ? 1 - bubble.u * bubble.u : 1

            // The container; a release that acts opens it into a ring that grows and goes
            Rectangle {
                anchors.centerIn: parent
                width: bubble.size * (bubble.phase === 2 ? 1 + 1.1 * bubble.u : 1)
                height: width
                radius: width / 2
                color: bubble.phase === 2 ? "transparent" : bubble.bold ? bubble.accent : Theme.surfaceContainerHighest
                border.color: bubble.accent
                border.width: bubble.phase === 2 ? bubble.size * 0.5 * Math.pow(1 - bubble.u, 2) : 0
                opacity: bubble.phase === 2 ? 1 - bubble.u : 1

                Behavior on color {
                    enabled: bubble.phase === 1

                    Motion.Tint {}
                }
            }

            Shell.MorphShape {
                readonly property real at: Math.max(0, Math.min(4.999, turn.value))
                readonly property int step: Math.floor(at)

                anchors.centerIn: parent
                width: bubble.size * 0.74
                height: width
                fromShape: bubble.shapes[step]
                toShape: bubble.shapes[step + 1]
                progress: at - step
                color: bubble.bold ? bubble.onAccent : bubble.accent
                // A quarter turn a notch; the arrow ends up pointing its way
                rotation: turn.value * 90 + (bubble.glyph === "arrow_back" ? 180 : 0)
                scale: bubble.phase === 2 ? 1 + 0.25 * bubble.u : turn.value < 0.5 ? 0.6 + 0.8 * turn.value : 1
                opacity: bubble.phase === 2 ? 1 - bubble.u : 1

                Behavior on color {
                    Motion.Tint {}
                }
            }

            // Until the shape is the arrow itself
            DIcon {
                anchors.centerIn: parent
                name: bubble.glyph
                size: bubble.size * 0.34
                color: turn.value < 0.5 ? Theme.surfaceText : bubble.onAccent
                opacity: bubble.bold ? 0 : 1

                Behavior on opacity {
                    Motion.Effect {}
                }
            }
        }
    }
}
