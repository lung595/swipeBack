import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml): Material 3 Expressive's own indicators,
// turned by the fingers in place of time. The bubble holds the loading indicator's shape,
// which clicks on to the next one at every fifth of the way with a spring's quarter turn; the
// screen's edge is a wavy progress line that fills from the bubble out to both ends. Once a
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
    // The knobs this style draws itself, of "fillOpacity" and "blur": the fills alone go
    // clear, and the blur is behind the container alone
    readonly property var handles: ["fillOpacity", "blur"]
    // The round rectangle to blur behind once "blur" is handled here, in this item's own
    // coordinates as drawn (mirrored too, if the style mirrors); no width: none. It never
    // fades: shrink it as the bubble leaves.
    readonly property rect blurRect: {
        if (!(blurRadius > 0))
            return Qt.rect(0, 0, 0, 0);
        const x = reduceMotion ? plain.blurRect.x + blurRadius : cx, y = reduceMotion ? plain.blurRect.y + blurRadius : height / 2 + sway;
        return Qt.rect((fromRight ? width - x : x) - blurRadius, y - blurRadius, 2 * blurRadius, 2 * blurRadius);
    }
    // The container alone, its hard edge under the rim; none once it opens into a ring (a
    // region has no hole). Plain.qml tells its own.
    readonly property real blurRadius: !blur || !shown ? 0 : reduceMotion ? plain.blurRadius : (phase === 1 || phase === 3) && cx + size / 2 > 0 ? Math.max(0, size / 2 * body.scale - 1.5) : 0

    // This style's own knobs (Knobs.js)
    readonly property bool arrowIcon: tweaks.armedGlyph === "icon"
    readonly property int detents: tweaks.detents ?? 5
    readonly property bool waves: tweaks.wave ?? true
    readonly property real waveHigh: (tweaks.waveHeight ?? 100) / 100
    readonly property bool pulses: tweaks.pulse ?? true

    // A see-through container keeps an edge: a rim, more opaque than the fill, always over half
    readonly property real rimOpacity: 1 - (1 - fillOpacity) / 2
    readonly property real rim: fillOpacity < 1 ? Math.max(2, 2 * stroke) : 0
    // The arrow's own colour is lost on a fill this clear: it takes the accent
    readonly property bool clear: fillOpacity < 0.5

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
    // (a disc that holds the arrow icon, if that is asked for)
    readonly property var shapes: ["circle", "softBurst", "cookie9", "pentagon", "sunny", "cookie4", "gem", "flower"].slice(0, detents).concat(arrowIcon ? "circle" : "arrow")
    readonly property int notch: phase === 3 ? 0 : bold ? detents : Math.min(detents - 1, Math.floor(k * detents))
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
            click.snapTo(notch === detents ? 1.2 : 1.1);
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
        running: bubble.phase === 1 && bubble.bold && bubble.waves && !Theme.springMotionDisabled
        onTriggered: bubble.run = (bubble.run + frameTime * 7) % (2 * Math.PI)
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
            stroke: bubble.stroke
            fill: bubble.fillOpacity
        }

        // The track the wave fills, the whole edge
        Rectangle {
            visible: !bubble.reduceMotion && bubble.waves
            x: line.x0 - width / 2
            width: 2 * bubble.stroke
            height: stage.height
            color: Theme.outlineVariant
            opacity: bubble.phase === 1 ? Math.min(0.6, bubble.k * 3) : 0.6 * (1 - bubble.u)
        }

        // The wave along the edge, from the bubble out (wave.frag): to `reach` each way, its
        // height `swell`, and the swell a release sends out, `pulseAt` from the middle
        ShaderEffect {
            id: line

            readonly property size res: Qt.size(width, height)
            // Against the edge whatever its height and thickness: its troughs just touch it
            readonly property real x0: (4.5 * bubble.waveHigh + 2 * bubble.stroke - 0.5) * bubble.sizeScale
            readonly property real mid: height / 2 + bubble.sway
            readonly property real reach: bubble.fill * (height / 2 + Math.abs(bubble.sway))
            // It starts at the container's rim where that sits on it (a clear one would show
            // it through): half the chord
            readonly property real gap: {
                const r = bubble.size / 2 * body.scale + thick + 1.5, off = x0 - bubble.cx;
                return bubble.phase !== 2 && r > Math.abs(off) ? Math.sqrt(r * r - off * off) : 0;
            }
            // Calm at first, higher with the way gone, highest once it would act
            readonly property real swell: (bubble.bold ? 4.5 : 1 + 2 * Math.min(1, bubble.k)) * bubble.waveHigh * bubble.sizeScale * (bubble.phase === 2 ? 1 - bubble.u : 1)
            readonly property real pitch: 2 * Math.PI / (34 * bubble.sizeScale)
            readonly property real travel: bubble.k * 9 + bubble.run
            readonly property real pulse: bubble.phase === 2 && bubble.pulses ? 7 * bubble.sizeScale * (1 - bubble.u) : 0
            readonly property real pulseAt: bubble.u * reach
            readonly property real thick: (bubble.bold ? 2 : 1.5) * bubble.sizeScale * bubble.stroke
            readonly property real dpr: Screen.devicePixelRatio
            readonly property color tint: bubble.accent

            width: Math.ceil(x0 + (4.5 * bubble.waveHigh + 7 + 2 * bubble.stroke) * bubble.sizeScale) + 1
            height: stage.height
            visible: !bubble.reduceMotion && bubble.waves && reach >= gap + 2
            opacity: bubble.phase === 2 ? 1 - bubble.u * bubble.u : 1
            fragmentShader: Qt.resolvedUrl("wave.frag.qsb")
        }

        Item {
            id: body

            x: bubble.cx - width / 2
            y: stage.height / 2 - height / 2 + bubble.sway
            width: bubble.size
            height: width
            visible: !bubble.reduceMotion
            scale: click.value * (bubble.phase === 3 ? 1 - 0.3 * bubble.u : 1)
            // With the blur under it, it goes back behind the edge whole: a blur cannot fade
            opacity: bubble.phase === 3 && !bubble.blur ? 1 - bubble.u * bubble.u : 1

            // The container; a release that acts opens it into a ring that grows and goes, the
            // sooner thin the thinner the lines
            Rectangle {
                readonly property color paint: bubble.bold ? bubble.accent : Theme.surfaceContainerHighest

                anchors.centerIn: parent
                width: bubble.size * (bubble.phase === 2 ? 1 + 1.1 * bubble.u : 1)
                height: width
                radius: width / 2
                color: bubble.phase === 2 ? "transparent" : Theme.withAlpha(paint, bubble.fillOpacity)
                border.color: Theme.withAlpha(paint, bubble.rimOpacity)
                border.width: bubble.phase === 2 ? bubble.size * 0.5 * Math.pow(1 - bubble.u, 2 / bubble.stroke) : bubble.rim
                opacity: bubble.phase === 2 ? 1 - bubble.u : 1

                Behavior on color {
                    enabled: bubble.phase === 1

                    Motion.Tint {}
                }
                Behavior on border.color {
                    enabled: bubble.phase === 1

                    Motion.Tint {}
                }
            }

            Item {
                anchors.fill: parent
                scale: bubble.phase === 2 ? 1 + 0.25 * bubble.u : 1
                opacity: bubble.phase === 2 ? 1 - bubble.u : 1

                Shell.MorphShape {
                    readonly property real at: Math.max(0, Math.min(bubble.detents - 0.001, turn.value))
                    readonly property int step: Math.floor(at)

                    anchors.centerIn: parent
                    width: bubble.size * 0.74
                    height: width
                    fromShape: bubble.shapes[step]
                    toShape: bubble.shapes[step + 1]
                    progress: at - step
                    color: bubble.bold && !bubble.arrowIcon && !bubble.clear ? bubble.onAccent : bubble.accent
                    // A quarter turn a notch; the arrow ends up pointing its way
                    rotation: (turn.value - bubble.detents + 1) * 90 + (bubble.glyph === "arrow_back" ? 180 : 0)
                    scale: turn.value < 0.5 ? 0.6 + 0.8 * turn.value : 1

                    Behavior on color {
                        Motion.Tint {}
                    }
                }

                // Until the shape is the arrow itself; where the icon is the arrow, it grows
                DIcon {
                    anchors.centerIn: parent
                    name: bubble.glyph
                    size: bubble.size * (bubble.bold && bubble.arrowIcon ? 0.5 : 0.34)
                    color: turn.value < 0.5 ? Theme.surfaceText : bubble.onAccent
                    opacity: bubble.bold && !bubble.arrowIcon ? 0 : 1

                    Behavior on opacity {
                        Motion.Effect {}
                    }
                    Behavior on size {
                        Motion.Spatial {}
                    }
                }
            }
        }
    }
}
