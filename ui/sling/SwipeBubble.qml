import QtQuick
import QtQuick.Shapes
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml): the screen's edge is an elastic the
// fingers draw like a sling, the bubble in its pouch. Drawn far enough it is taut: the
// bubble turns into a primary cookie and trembles. A release that acts slings it out the way
// its arrow points and leaves the elastic humming; one that does not lets it sink back, slack.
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
    readonly property real stageWidth: Math.ceil(pull * (1 + give) + size * 1.5)
    readonly property real stageHeight: Math.ceil(half * 2 + 16)
    // The knobs this style draws itself: the fills thin and the lines stay, the blur is a
    // disc within the bubble alone
    readonly property var handles: ["fillOpacity", "blur"]
    // The room to blur behind, as drawn at the left edge. The compositor's edge is hard and
    // never fades: it keeps within the bubble's narrowest, under its rim, on whole
    // pixels, and shrinks to nothing as the bubble goes. A whole fill hides it: none then.
    readonly property rect hole: {
        if (!blur || !shown)
            return Qt.rect(0, 0, 0, 0);
        if (reduceMotion)
            return plain.blurRect;
        const r = shape.thin * size * shape.scale - 0.5;
        // Never past the edge, and gone with the bubble as it sinks back
        const f = Math.max(0, Math.min(1, cx / r)) * (phase === 3 ? 1 - u * u : 1);
        const w = Math.floor(2 * r * Math.min(1, squeeze.xScale) * f), h = Math.floor(2 * r * Math.min(1, squeeze.yScale) * f);
        return fillOpacity >= 1 || w < 4 ? Qt.rect(0, 0, 0, 0) : Qt.rect(Math.round(cx - w / 2), Math.round(height / 2 + sway - h / 2), w, h);
    }
    // In this item's own coordinates as drawn: mirrored at the right edge
    readonly property rect blurRect: fromRight ? Qt.rect(width - hole.x - hole.width, hole.y, hole.width, hole.height) : hole
    readonly property real blurRadius: reduceMotion ? plain.blurRadius : Math.min(hole.width, hole.height) / 2

    // This style's own knobs, each 1 as designed (Knobs.js)
    readonly property real tense: (tweaks.tension ?? 100) / 100
    readonly property real twang: (tweaks.twang ?? 100) / 100
    // The membrane's alpha once taut, 0.6 of it while slack: none at 0, 0.2 at the default 50
    // (as designed), whole at 100. Its own: the common opacity thins the bubble alone.
    readonly property real skin: Math.min(1, 0.2 * Math.pow((tweaks.membrane ?? 50) / 50, 2.33))
    // A taut membrane stronger than designed nears the cookie's own colour: the cookie's rim
    // turns to the arrow's colour with it, 0 to 1, so it never melts into the skin
    readonly property real liner: taut ? Math.max(0, (skin - 0.2) / 0.8) : 0
    // The elastic's line, and the bubble's rim once its fill thins
    readonly property real wire: (taut ? 3 : 2) * stroke

    readonly property color accent: tint
    readonly property color onAccent: onTint
    // It follows the fingers up and down a little: at most this far
    readonly property real sway: drift * size * 0.9
    // Drawn for the left edge and mirrored for the right one: the arrow is told the other way there
    readonly property string glyph: forward !== fromRight ? "arrow_forward" : "arrow_back"

    readonly property real size: Math.round(Theme.buttonHeightM * 0.8 * sizeScale)
    // The way one reach of the fingers is on screen
    readonly property real pull: Theme.buttonHeightM * 1.5 * sizeScale
    // Half the elastic's length along the edge
    readonly property real half: pull * 2.8 * (tweaks.length ?? 100) / 100
    // The pouch's radius: the bubble's, and a little air (more for a thicker line)
    readonly property real pouch: size / 2 + 2 + stroke

    // The way gone, kept as the fingers left it while the bubble goes
    property real kept: 0
    readonly property real k: live ? t : kept
    // 0 away, 1 with the fingers, 2 slung (it acted), 3 sinking back (it did not)
    property int phase: 0
    readonly property bool taut: phase === 1 ? armed : phase === 2
    // The exit's clock, 0 to 1, and where the bubble was when the fingers left
    property real u: 0
    property real spot: 0
    // Out of sight behind the edge
    readonly property real away: -size * 0.62
    // Past the reach the elastic resists: it gives less and less, and less still the tenser
    readonly property real give: 0.4 / tense
    readonly property real want: away + (pull - away) * (k <= 1 ? k : 1 + give * (1 - 1 / (1 + (k - 1) * 1.6)))

    // The sling: the pouch comes back to the edge in `snap`, a quarter of a swing, the
    // bubble flies on at the speed it had there and the elastic swings on alone, fading
    readonly property real lasts: Theme.expressiveDurations.expressiveSlowSpatial * 1.6
    readonly property real beat: 0.14
    // A faster fling is a shorter way back to the edge; the elastic swings on at its own beat
    readonly property real snap: beat * 100 / (tweaks.speed ?? 100)
    // With no twang there is nothing to wait for once the bubble is out
    readonly property real ends: twang > 0 ? 1 : Math.min(1, snap * 2.5)
    readonly property real drawn: Math.max(spot + pouch, pull * 0.6)
    readonly property real swing: u < snap ? Math.cos(u / snap * Math.PI / 2) : -0.6 * twang * (1 - u) * Math.exp(-(u - snap) * 2.4) * Math.sin((u - snap) / beat * Math.PI / 0.9)
    // The bubble's middle, from the edge
    readonly property real cx: {
        if (phase === 2)
            return u < snap ? (spot + pouch) * swing - pouch : -pouch - drawn * Math.PI / 2 * (u - snap) / snap;
        if (phase === 3)
            return spot + (away - spot) * u;
        return follow.value + tremble;
    }
    // How far the elastic's middle stands off the edge
    readonly property real apex: phase === 2 ? Math.max(0, (u < snap ? spot + pouch : drawn) * swing) : Math.max(0, cx + pouch)
    // Drawn taut it trembles: 0 until past the reach
    property real tremble: 0

    onTChanged: if (live)
        kept = t
    onWantChanged: if (phase === 1)
        follow.retarget(want)
    onLiveChanged: {
        sling.stop();
        sink.stop();
        if (reduceMotion) {
            phase = 0;
            return;
        }
        if (live) {
            if (phase === 0)
                follow.snapTo(away);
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
        sling.stop();
        sink.stop();
        u = 0;
        if (outcome === "back" || outcome === "forward") {
            phase = 2;
            sling.start();
        } else {
            phase = 3;
            sink.start();
        }
    }

    SpringMotion {
        id: follow

        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        // Tenser, it holds the bubble closer to the fingers, as damped as before
        stiffness: Theme.springPreset("fastSpatial", Theme.currentAnimationBaseDuration).stiffness * bubble.tense * bubble.tense
        damping: Theme.springPreset("fastSpatial", Theme.currentAnimationBaseDuration).damping * bubble.tense
        positionEpsilon: 0.1
        velocityEpsilon: 2
    }

    NumberAnimation {
        id: sling

        target: bubble
        property: "u"
        from: 0
        to: bubble.ends
        duration: bubble.lasts * bubble.ends
        onFinished: bubble.phase = 0
    }

    NumberAnimation {
        id: sink

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveDefaultSpatial / bubble.tense
        easing.type: Easing.BezierSpline
        easing.bezierCurve: Theme.expressiveCurves.expressiveEffects
        onFinished: bubble.phase = 0
    }

    FrameAnimation {
        property real time: 0

        running: bubble.phase === 1 && bubble.k > 1 && !Theme.springMotionDisabled
        onRunningChanged: if (!running)
            bubble.tremble = 0
        onTriggered: {
            time += frameTime;
            bubble.tremble = Math.sin(time * 190) * Math.min(1.4, (bubble.k - 1) * 3) * bubble.tense;
        }
    }

    // The elastic from one peg to the other, round the pouch while the bubble is in it
    function line(apex, cx, held) {
        const mid = height / 2, points = [Qt.point(0, mid - half)];
        if (apex > 0.5 && held) {
            // Where the elastic meets the pouch, from the peg above and the one below
            const up = Math.atan2(-half - sway, -cx) + Math.acos(Math.min(1, pouch / Math.hypot(cx, half + sway)));
            const down = -Math.atan2(-half + sway, -cx) - Math.acos(Math.min(1, pouch / Math.hypot(cx, half - sway)));
            for (let i = 0; i <= 12; i++) {
                const a = up + (down - up) * i / 12;
                points.push(Qt.point(cx + pouch * Math.cos(a), mid + sway + pouch * Math.sin(a)));
            }
        } else if (apex > 0.5) {
            for (let i = 1; i < 24; i++) {
                const y = i / 12 - 1;
                points.push(Qt.point(apex * Math.pow(1 - y * y, 2), mid + y * half));
            }
        }
        points.push(Qt.point(0, mid + half));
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
            stroke: bubble.stroke
            fill: bubble.fillOpacity
        }

        Shape {
            id: elastic

            readonly property var points: bubble.shown ? bubble.line(bubble.apex, bubble.cx, bubble.phase !== 2 || bubble.u < bubble.snap) : []
            property color ink: bubble.taut ? bubble.accent : Theme.outline

            anchors.fill: parent
            visible: !bubble.reduceMotion
            preferredRendererType: Shape.CurveRenderer

            Behavior on ink {
                Motion.Tint {}
            }

            ShapePath {
                strokeColor: "transparent"
                strokeWidth: 0
                fillColor: Theme.withAlpha(elastic.ink, bubble.skin * (bubble.taut ? 1 : 0.6))

                PathPolyline {
                    path: elastic.points
                }
            }

            ShapePath {
                fillColor: "transparent"
                strokeColor: elastic.ink
                strokeWidth: bubble.wire
                capStyle: ShapePath.RoundCap
                joinStyle: ShapePath.RoundJoin

                PathPolyline {
                    path: elastic.points
                }
            }
        }

        // The pegs the elastic hangs from, half behind the edge
        Repeater {
            model: 2

            Rectangle {
                required property int index

                x: -width / 2
                y: stage.height / 2 + (index ? 1 : -1) * bubble.half - height / 2
                width: 8 + 4 * bubble.stroke
                height: width
                radius: width / 2
                color: elastic.ink
                visible: !bubble.reduceMotion
                scale: Math.min(1, bubble.apex / (bubble.pull * 0.3))
            }
        }

        Item {
            id: body

            // As fast as it flies, 0 to 1: it stretches the way it goes
            readonly property real flight: bubble.phase === 2 ? Math.min(1, bubble.u / bubble.snap) : 0
            // The elastic squeezes it as it tightens
            readonly property real grip: bubble.phase === 1 ? Math.max(0, Math.min(1.3, (bubble.k - 0.5) * 2)) * bubble.tense : 0

            x: bubble.cx - width / 2
            y: stage.height / 2 - height / 2 + bubble.sway
            rotation: bubble.drift * 8
            width: bubble.size
            height: width
            visible: !bubble.reduceMotion
            opacity: bubble.phase === 3 ? 1 - bubble.u * bubble.u : 1
            transform: Scale {
                id: squeeze

                origin.x: body.width / 2
                origin.y: body.height / 2
                xScale: 1 + 0.45 * body.flight - 0.07 * body.grip
                yScale: 1 - 0.22 * body.flight + 0.05 * body.grip
            }

            Shell.MorphShape {
                id: shape

                anchors.fill: parent
                fromShape: "circle"
                toShape: "cookie9"
                progress: bubble.taut ? 1 : 0
                // Its narrowest, in sizes: where the blur must stay within
                readonly property real thin: Math.min(...fromProfile) + (Math.min(...toProfile) - Math.min(...fromProfile)) * clampedProgress
                // Its outline, the line's width within: [] while the fill is whole and the
                // membrane no stronger than designed
                readonly property var rim: {
                    const points = [];
                    if ((bubble.fillOpacity >= 1 && bubble.skin <= 0.2) || Theme.shapeScale === 0)
                        return points;
                    for (let i = 0; i <= samples; i++) {
                        const n = i % samples, a = -Math.PI + 2 * Math.PI * n / samples;
                        const r = (fromProfile[n] + (toProfile[n] - fromProfile[n]) * clampedProgress) * width - bubble.wire / 2;
                        points.push(Qt.point(width / 2 + Math.cos(a) * r, height / 2 + Math.sin(a) * r));
                    }
                    return points;
                }

                color: Theme.withAlpha(bubble.taut ? bubble.accent : Theme.surfaceContainerHighest, bubble.fillOpacity)
                // It rolls with the way drawn, and a notch more once taut
                rotation: Math.min(1.4, bubble.k) * 70 + (bubble.taut ? 20 : 0)
                scale: bubble.taut ? 1.1 : bubble.phase === 3 ? 0.9 - 0.2 * bubble.u : 0.9

                Behavior on progress {
                    Motion.Spatial {}
                }
                Behavior on color {
                    Motion.Tint {}
                }
                Behavior on rotation {
                    Motion.Spatial {}
                }
                Behavior on scale {
                    Motion.Spatial {}
                }

                // The fill thins, its rim does not: the bubble keeps its shape on any
                // wallpaper and the blur's hard edge is under it
                Shape {
                    anchors.fill: parent
                    visible: shape.rim.length > 0
                    preferredRendererType: Shape.CurveRenderer

                    ShapePath {
                        fillColor: "transparent"
                        strokeColor: Qt.tint(Theme.withAlpha(shape.color, 1), Theme.withAlpha(bubble.onAccent, bubble.liner))
                        strokeWidth: bubble.wire
                        // Round too where its two ends meet
                        capStyle: ShapePath.RoundCap
                        joinStyle: ShapePath.RoundJoin

                        PathPolyline {
                            path: shape.rim
                        }
                    }
                }
            }

            // The arrow's own ground, the fill's colour unthinned: unseen on a whole fill, it
            // keeps the arrow readable on a thin one over any wallpaper
            DIcon {
                anchors.centerIn: parent
                visible: bubble.fillOpacity < 1
                name: bubble.glyph
                size: bubble.size * 0.45 + 4
                weight: 700
                color: Theme.withAlpha(shape.color, 1)
            }

            DIcon {
                anchors.centerIn: parent
                name: bubble.glyph
                size: bubble.size * 0.45
                color: bubble.taut ? bubble.onAccent : Theme.surfaceText

                Behavior on color {
                    Motion.Tint {}
                }
            }
        }
    }
}
