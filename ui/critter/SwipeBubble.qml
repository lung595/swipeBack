import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml): a small creature lives behind the screen's
// edge. It peeks out at the fingers, holds back through the middle of the way (it bristles
// and shivers), then gives way: it hops free, a primary flower, and breathes while held. A
// release that acts sends it rolling home in one glad turn; one that does not, and it shakes
// its head, goes grey and backs away.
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
    // The window it needs at its edge
    readonly property real stageWidth: Math.ceil(pull * 1.35 + size * 1.5)
    readonly property real stageHeight: Math.ceil(size * 4)
    // The knobs this style draws itself, of "fillOpacity" and "blur"; ui/Stage.qml does the
    // others plainly (all of it fades as one, the blur is behind all it draws)
    readonly property var handles: ["fillOpacity", "blur"]
    // The round rectangle to blur behind once "blur" is handled here, in this item's own
    // coordinates as drawn (mirrored too, if the style mirrors); no width: none. It never
    // fades: shrink it as the bubble leaves.
    readonly property rect blurRect: {
        // Nothing shows through an opaque fill: no work for the compositor
        if (!blur || fillOpacity > 0.98)
            return Qt.rect(0, 0, 0, 0);
        // Plain.qml's own disc, or inside its heart by a pixel and a half: the region's edge is hard
        const p = plain.blurRect, r = reduceMotion ? p.width / 2 : phase === 0 ? 0 : morph.inner * size * morph.scale * Math.min(squash.xScale, squash.yScale) * (phase === 3 ? 1 - ease(0.45, 0.7, u) : 1) - 1.5;
        if (r <= 0)
            return Qt.rect(0, 0, 0, 0);
        const cx = reduceMotion ? p.x + r : body.x + size / 2, cy = reduceMotion ? p.y + r : body.y + size / 2;
        return Qt.rect((fromRight ? width - cx : cx) - r, cy - r, r * 2, r * 2);
    }
    readonly property real blurRadius: blurRect.width / 2

    // Its own knobs, as designed when one is not given
    readonly property bool eyes: tweaks.eyes ?? false
    readonly property real shy: (tweaks.shyness ?? 50) / 100
    readonly property real bounce: (tweaks.bounce ?? 100) / 100
    readonly property real turns: tweaks.roll ?? 1
    readonly property bool shakes: tweaks.headShake ?? true
    // The blur's hard edge wants half a fill over it at least
    readonly property real dense: blur ? Math.max(0.5, fillOpacity) : fillOpacity
    readonly property color line: bold ? accent : Theme.outline

    readonly property color accent: tint
    readonly property color onAccent: onTint
    // It follows the fingers up and down a little: at most this far
    readonly property real sway: drift * size * 0.9
    // Drawn for the left edge and mirrored for the right one: the arrow is told the other way there
    readonly property string glyph: forward !== fromRight ? "arrow_forward" : "arrow_back"

    readonly property real size: Math.round(Theme.buttonHeightM * 0.82 * sizeScale)
    // The way one reach of the fingers is on screen
    readonly property real pull: Theme.buttonHeightM * 1.35 * sizeScale

    // The way gone, kept as the fingers left it while the creature goes
    property real kept: 0
    readonly property real k: live ? t : kept
    // 0 away, 1 with the fingers, 2 rolling home (it acted), 3 backing away (it did not)
    property int phase: 0
    // It gave way: free, and glad of it
    readonly property bool bold: phase === 1 ? armed : phase === 2
    // The exit's clock, 0 to 1, and where it stood when the fingers left
    property real u: 0
    property real spot: 0
    // Out of sight behind the edge
    readonly property real away: -size * 0.66
    // The share of the way it gives through the middle: a third of an even pace at 50, none at 100
    readonly property real mid: 0.42 * Math.pow(1 - shy, Math.log2(3))
    // Out quickly for a look, slow through the middle, then all the way
    readonly property real out: (1 - mid) / 0.86 * (0.36 * ease(0, 0.2, k) + 0.5 * ease(0.62, 1, k)) + mid * ease(0.2, 0.62, k) + (k > 1 ? 0.3 * (1 - 1 / (1 + (k - 1) * 1.5)) : 0)
    readonly property real want: away + (pull - away) * out
    // How hard it holds back, 0 to 1: most just before it gives way
    readonly property real strain: bold || phase !== 1 ? 0 : ease(0.25, 0.95, k) * Math.min(1, shy * 2)
    // The fingers are going back to the edge: it loses heart
    property bool backing: false
    property real before: 0
    // Seconds with the fingers, for its shiver, breath and blink
    property real time: 0
    // Its hop as it gives way, in px up
    property real hop: 0
    // 0 calm and round, 1 bristling, 2 free
    property real mood: bold ? 2 : strain * 0.85

    function ease(a, b, x) {
        const y = Math.max(0, Math.min(1, (x - a) / (b - a)));
        return y * y * (3 - 2 * y);
    }

    onTChanged: if (live)
        kept = t
    onKChanged: {
        if (phase === 1 && Math.abs(k - before) > 0.004)
            backing = k < before;
        before = k;
    }
    onWantChanged: if (phase === 1)
        follow.retarget(want)
    onBoldChanged: if (bold && phase === 1)
        leap.restart()
    onLiveChanged: {
        home.stop();
        retreat.stop();
        if (reduceMotion) {
            phase = 0;
            return;
        }
        if (live) {
            if (phase === 0) {
                follow.snapTo(away);
                time = 0;
            }
            backing = false;
            phase = 1;
            follow.retarget(want);
            return;
        }
        spot = follow.value;
        follow.snapTo(spot);
        leave();
    }
    // SwipeBack.qml tells the outcome just after the fingers leave: it may still be to come
    onOutcomeChanged: if (!live && phase === 3)
        leave()

    function leave() {
        home.stop();
        retreat.stop();
        u = 0;
        if (outcome === "back" || outcome === "forward") {
            phase = 2;
            home.start();
        } else {
            phase = 3;
            retreat.start();
        }
    }

    Behavior on mood {
        Motion.Spatial {}
    }

    // Looser than DMS's own: a creature bounces
    SpringMotion {
        id: follow

        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        stiffness: Theme.springPreset("default", Theme.currentAnimationBaseDuration).stiffness
        damping: Theme.springPreset("default", Theme.currentAnimationBaseDuration).damping * Math.pow(0.62, bubble.bounce)
        positionEpsilon: 0.1
        velocityEpsilon: 2
    }

    FrameAnimation {
        running: bubble.phase === 1 && !Theme.springMotionDisabled
        onTriggered: bubble.time += frameTime
    }

    SequentialAnimation {
        id: leap

        NumberAnimation {
            target: bubble
            property: "hop"
            to: bubble.size * 0.34 * bubble.bounce
            duration: Theme.expressiveDurations.expressiveFastEffects
            easing.type: Easing.OutQuad
        }
        NumberAnimation {
            target: bubble
            property: "hop"
            to: 0
            duration: Theme.expressiveDurations.expressiveDefaultSpatial
            easing.type: Easing.OutBounce
        }
    }

    NumberAnimation {
        id: home

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.5
        onFinished: bubble.phase = 0
    }

    NumberAnimation {
        id: retreat

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.7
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
            fill: bubble.dense
        }

        // The slot it lives behind, half in the edge: it opens as the creature comes out
        // and swallows once it is home
        Rectangle {
            readonly property real gulp: bubble.phase === 2 ? Math.sin(Math.PI * bubble.ease(0.55, 1, bubble.u)) : 0

            visible: !bubble.reduceMotion
            x: -width / 2
            y: (stage.height - height) / 2 + bubble.sway * 0.35
            // Half as fast past 1: a thick slot is a wall
            width: (Math.min(10 * bubble.stroke, 5 + 5 * bubble.stroke) + 8 * gulp) * bubble.sizeScale
            height: bubble.size * (1 + 0.8 * Math.min(1.2, bubble.phase === 1 ? bubble.out : 1) - 0.5 * gulp)
            radius: width / 2
            color: bubble.line
            opacity: bubble.phase === 1 ? Math.min(1, bubble.out * 5) : 1 - bubble.ease(0.8, 1, bubble.u)

            Behavior on color {
                Motion.Tint {}
            }
        }

        Item {
            id: body

            // Stretched the way it moves, as much as it is fast
            readonly property real dash: bubble.phase === 1 ? Math.min(0.24, Math.abs(follow.velocity) / (2400 * bubble.sizeScale)) : bubble.phase === 2 ? 0.2 * Math.sin(Math.PI * bubble.u) : 0
            readonly property real shiver: bubble.strain * bubble.strain * bubble.shy * 2
            readonly property real breath: bubble.bold && bubble.phase === 1 ? 0.035 * Math.sin(bubble.time * 4.4) : 0
            // Home: one whole turn, the way it rolls; no: its head, three times
            readonly property real turn: bubble.phase === 2 ? -360 * bubble.turns * (1 - Math.pow(1 - bubble.u, 3)) : bubble.phase === 3 && bubble.shakes ? Math.sin(bubble.u * Math.PI * 6) * 16 * Math.pow(1 - bubble.u, 1.5) : 0

            x: (bubble.phase === 2 ? bubble.spot + (bubble.away - bubble.spot) * bubble.u * bubble.u : bubble.phase === 3 ? bubble.spot + (bubble.away - bubble.spot) * bubble.ease(0.35, 1, bubble.u) : follow.value) - width / 2
            y: stage.height / 2 - height / 2 + bubble.sway - bubble.hop - (bubble.phase === 2 ? bubble.size * 0.5 * Math.sin(Math.PI * Math.min(1, bubble.u * 1.6)) : 0) + Math.sin(bubble.time * 151) * shiver * 1.2
            width: bubble.size
            height: width
            visible: !bubble.reduceMotion
            opacity: bubble.phase === 3 ? 1 - bubble.ease(0.7, 1, bubble.u) : 1
            // It leans out to look, and back from its own speed
            rotation: bubble.drift * 10 + (bubble.phase === 1 ? -16 * (1 - bubble.ease(0, 0.55, bubble.k)) - Math.max(-12, Math.min(12, follow.velocity / 110)) + Math.sin(bubble.time * 127) * shiver * 2.4 : 0) + turn
            transform: Scale {
                id: squash

                origin.x: body.width / 2
                origin.y: body.height / 2
                xScale: (1 + body.dash + 0.1 * bubble.strain) * (1 + body.breath)
                yScale: (1 - body.dash * 0.6 - 0.06 * bubble.strain - (bubble.backing && bubble.phase === 1 ? 0.07 : 0)) * (1 + body.breath)
            }

            Shell.MorphShape {
                id: morph

                readonly property var shapes: ["circle", "verySunny", "flower"]
                readonly property real at: Math.max(0, Math.min(2, bubble.mood))
                readonly property int step: at >= 1 ? 1 : 0
                property color ink: bubble.bold ? bubble.accent : Theme.surfaceContainerHighest
                // The widest circle within it, in sides (DMS draws a square where the theme has no shapes)
                readonly property real innerFrom: Math.min(...fromProfile)
                readonly property real innerTo: Math.min(...toProfile)
                readonly property real inner: Theme.shapeScale === 0 ? 0.5 : innerFrom + (innerTo - innerFrom) * clampedProgress
                // Its outline, as DMS draws the fill
                readonly property var rim: {
                    const w = width;
                    if (Theme.shapeScale === 0)
                        return [Qt.point(0, 0), Qt.point(w, 0), Qt.point(w, w), Qt.point(0, w), Qt.point(0, 0)];
                    if (morphing)
                        return outline;
                    const radii = clampedProgress >= 1 ? toProfile : fromProfile, points = [];
                    for (let i = 0; i <= samples; i++) {
                        const angle = -Math.PI + 2 * Math.PI * i / samples, r = radii[i % samples] * w;
                        points.push(Qt.point(w / 2 + Math.cos(angle) * r, w / 2 + Math.sin(angle) * r));
                    }
                    return points;
                }

                anchors.fill: parent
                fromShape: shapes[step]
                toShape: shapes[step + 1]
                progress: at - step
                color: Qt.rgba(ink.r, ink.g, ink.b, ink.a * bubble.fillOpacity)
                scale: bubble.bold ? 1.14 : bubble.phase === 3 ? 0.9 - 0.25 * bubble.u : 0.76 + 0.2 * Math.min(1, bubble.out)

                Behavior on ink {
                    Motion.Tint {}
                }
                Behavior on scale {
                    Motion.Spatial {}
                }

                // Its heart: under a blur the middle is half a fill at least, the petals as thin as asked
                Rectangle {
                    readonly property real more: 1 - (1 - bubble.dense) / Math.max(0.5, 1 - bubble.fillOpacity)

                    anchors.centerIn: parent
                    visible: bubble.dense > bubble.fillOpacity
                    width: morph.inner * morph.width * 2
                    height: width
                    radius: width / 2
                    color: Qt.rgba(morph.ink.r, morph.ink.g, morph.ink.b, morph.ink.a * more)
                }

                Shape {
                    anchors.fill: parent
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        // As thick on screen whatever its size
                        strokeWidth: 1.5 * bubble.stroke * bubble.sizeScale / morph.scale
                        strokeColor: bubble.line
                        fillColor: "transparent"
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin

                        Behavior on strokeColor {
                            Motion.Tint {}
                        }

                        PathPolyline {
                            path: morph.rim
                        }
                    }
                }
            }

            // Its head stays upright as its body rolls: the arrow its face, eyes over it if it has any
            Item {
                id: head

                // Where its eyes are, -1 to the edge, 1 away from it: on the fingers that pull it,
                // on the edge when it loses heart, then the way the arrow points
                property real look: bubble.phase === 3 ? 0 : bubble.bold ? (bubble.glyph === "arrow_back" ? -1 : 1) : bubble.backing ? -1 : bubble.strain

                anchors.fill: parent
                rotation: -body.turn

                Behavior on look {
                    Motion.Spatial {}
                }

                // It looks where it is pulled, blinks at rest, and falls when it loses heart
                DIcon {
                    id: face

                    readonly property bool blink: bubble.phase === 1 && bubble.time % 2.7 > 2.59

                    anchors.centerIn: parent
                    anchors.horizontalCenterOffset: (bubble.strain * 2.5 - (bubble.backing && bubble.phase === 1 ? 3 : 0)) * bubble.sizeScale
                    // With eyes over it, it is the mouth
                    anchors.verticalCenterOffset: bubble.eyes ? bubble.size * 0.1 : 0
                    name: bubble.glyph
                    size: bubble.size * (bubble.eyes ? 0.4 : 0.45)
                    weight: Math.round(bubble.stroke <= 1 ? 400 * bubble.stroke : 400 + 200 * (bubble.stroke - 1))
                    color: bubble.bold ? bubble.onAccent : Theme.surfaceText
                    scale: bubble.bold ? 1.12 : bubble.backing && bubble.phase === 1 ? 0.8 : 0.95
                    transform: Scale {
                        origin.y: bubble.size * 0.225
                        yScale: face.blink && !bubble.eyes ? 0.15 : 1
                    }

                    Behavior on color {
                        Motion.Tint {}
                    }
                    Behavior on scale {
                        Motion.Spatial {}
                    }
                }

                // Shut for a blink and for a no
                Repeater {
                    model: bubble.eyes ? 2 : 0

                    Rectangle {
                        x: head.width * (0.37 + 0.26 * index + 0.05 * head.look) - width / 2
                        y: head.height * (0.3 + 0.04 * bubble.drift) - height / 2
                        width: Math.max(3, head.width * 0.11)
                        height: face.blink || bubble.phase === 3 ? width * 0.25 : width
                        radius: height / 2
                        color: face.color
                        scale: face.scale
                    }
                }
            }
        }
    }
}
