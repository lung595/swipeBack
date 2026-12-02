import QtQuick
import QtQuick.Effects
import qs.Common
import qs.DCommon.Widgets
import ".."

// Two fingers across the touchpad (SwipeBack.qml): the screen's edge is wet, and the fingers
// draw a drop out of it. It follows them thickly, a little late, on a neck that thins with
// the way gone (drop.frag). Once a release would act the neck breaks: the drop is free and
// quivers. A release that acts sends it on into the screen while a ripple runs out along
// the edge; one that does not, and the edge drinks it back.
// Of the common knobs: the fill's opacity thins the liquid's body alone (its meniscus, its
// glint and the arrow stay), the blur is behind the drop's body only, and the stroke is how
// thick the film, the neck's last thread and the meniscus are.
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
    // How opaque the fills are, 0.2 to 1: the liquid's body here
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
    readonly property real stageWidth: Math.ceil(pull + size * 3.4)
    readonly property real stageHeight: 0
    // The common knobs this style draws itself (ui/Stage.qml then leaves them alone)
    readonly property var handles: ["fillOpacity", "blur"]
    // The round rectangle to blur behind once "blur" is handled here, in this item's own
    // coordinates as drawn (mirrored too, if the style mirrors); no width: none. It never
    // fades: shrink it as the bubble leaves.
    readonly property rect blurRect: !blur ? Qt.rect(0, 0, 0, 0) : reduceMotion ? Qt.rect(fromRight ? width - plain.blurRect.x - plain.blurRect.width : plain.blurRect.x, plain.blurRect.y, plain.blurRect.width, plain.blurRect.height) : blurRadius < 3 || cx + blurRadius < 2 ? Qt.rect(0, 0, 0, 0) : Qt.rect((fromRight ? width - cx : cx) - blurRadius, height / 2 + sway - blurRadius, blurRadius * 2, blurRadius * 2)
    // A circle in the drop's body, its hard edge under the meniscus; Plain.qml's own disc
    // with motion reduced. Nothing once the drop is mostly gone or back in the edge.
    readonly property real blurRadius: reduceMotion ? plain.blurRadius : phase === 0 ? 0 : Math.min(rx, ry) - Math.max(1, meniscus / 2)

    // The style's own knobs, scaled: 1 is as designed, but for the relief (0: flat)
    readonly property real thick: Math.pow(2, ((tweaks.viscosity ?? 50) - 50) / 25)
    readonly property real neckScale: (tweaks.neck ?? 100) / 100
    readonly property real rippleScale: (tweaks.ripple ?? 100) / 100
    readonly property real gloss: (tweaks.gloss ?? 100) / 100
    readonly property real relief: (tweaks.relief ?? 50) / 100

    readonly property color accent: tint
    readonly property color onAccent: onTint
    // It follows the fingers up and down a little: at most this far
    readonly property real sway: drift * size * 0.9
    // Drawn for the left edge and mirrored for the right one: the arrow is told the other way there
    readonly property string glyph: forward !== fromRight ? "arrow_forward" : "arrow_back"

    readonly property real size: Math.round(Theme.buttonHeightM * 0.8 * sizeScale)
    // The way one reach of the fingers is on screen
    readonly property real pull: Theme.buttonHeightM * 1.5 * sizeScale

    // The way gone, kept as the fingers left it while the drop goes
    property real kept: 0
    readonly property real k: live ? t : kept
    // 0 away, 1 with the fingers, 2 sent on (it acted), 3 drunk back (it did not)
    property int phase: 0
    // The neck is broken
    readonly property bool free: phase === 1 ? armed : phase === 2
    // The exit's clock, 0 to 1, and where the drop was when the fingers left
    property real u: 0
    property real spot: 0
    // Out of sight in the edge
    readonly property real away: -size * 0.6
    readonly property real want: away + (pull - away) * (k <= 1 ? k : 1 + 0.35 * (1 - 1 / (1 + (k - 1) * 1.5)))
    readonly property real cx: phase === 2 ? spot + size * 2 * (1 - Math.pow(1 - u, 2.4)) : phase === 3 ? spot + (away - spot) * u * u * u : follow.value
    // It gathers as it comes: small at first
    readonly property real r: size / 2 * (0.6 + 0.4 * Math.min(1, k)) * (phase === 2 ? 1 - u * u : 1)
    // Drawn long by its neck, and longer still as it is sent on
    readonly property real drawn: phase === 2 ? 0.28 * Math.pow(1 - u, 2) : phase === 1 && !free ? 0.16 * ease(0.45, 1, k) : 0
    // The neck holds (1) or is broken (0)
    property real hold: free ? 0 : 1
    // Half the neck's thickness: it thins with the way gone, down to a thread at the reach
    readonly property real neck: (size * 0.3 * (1 - ease(0.35, 1, k)) + 1.5 * sizeScale * stroke) * neckScale
    // The liquid's skin, which stays dense when its body is seen through
    readonly property real meniscus: (1 + 2 * stroke) * sizeScale
    // The drop's half-axes: wider then taller as it quivers, long as it is drawn
    readonly property real rx: Math.max(1, r * (1 + quiver.value + drawn))
    readonly property real ry: Math.max(1, r * (1 - quiver.value - drawn * 0.45))
    // On a body seen through the arrow is of the liquid's colour, haloed in onTint, which is
    // made for a full one: one of the two reads on whatever is behind
    readonly property real full: ease(0.45, 0.7, fillOpacity)
    readonly property color ink: Qt.rgba(tint.r + (onTint.r - tint.r) * full, tint.g + (onTint.g - tint.g) * full, tint.b + (onTint.b - tint.b) * full, 1)
    // The air between the edge's swell and the drop, which the neck has to cross
    readonly property real gap: Math.max(0, cx - r - 3 * sizeScale * stroke - bulge)
    // The edge's swell toward the drop, and its gulp as it drinks it back
    property real bulge: free || phase === 2 ? 0 : Math.max(0, Math.min(size * 0.5, cx * 0.4 + size * 0.15)) + (phase === 3 ? size * 0.35 * Math.sin(Math.PI * ease(0.55, 1, u)) : 0)

    function ease(a, b, x) {
        const y = Math.max(0, Math.min(1, (x - a) / (b - a)));
        return y * y * (3 - 2 * y);
    }

    onTChanged: if (live)
        kept = t
    onWantChanged: if (phase === 1)
        follow.retarget(want)
    onFreeChanged: {
        if (phase === 0 || reduceMotion)
            return;
        quiver.snapTo(free ? 0.26 : -0.14);
        quiver.retarget(0);
    }
    onLiveChanged: {
        send.stop();
        drink.stop();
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
        send.stop();
        drink.stop();
        u = 0;
        if (outcome === "back" || outcome === "forward") {
            phase = 2;
            send.start();
        } else {
            phase = 3;
            drink.start();
        }
    }

    Behavior on hold {
        NumberAnimation {
            duration: Theme.expressiveDurations.expressiveFastEffects
        }
    }
    Behavior on bulge {
        enabled: bubble.phase === 1

        Motion.Spatial {}
    }

    // Thick: it follows late and never overshoots (thinned right down, it wobbles a little)
    SpringMotion {
        id: follow

        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        stiffness: Theme.springPreset("slowSpatial", Theme.currentAnimationBaseDuration).stiffness / bubble.thick
        damping: Theme.springPreset("slowSpatial", Theme.currentAnimationBaseDuration).damping * (0.9 + 0.008 * (bubble.tweaks.viscosity ?? 50)) / Math.sqrt(bubble.thick)
        positionEpsilon: 0.1
        velocityEpsilon: 2
    }

    // Wider then taller and back, as the neck lets go or takes hold again
    SpringMotion {
        id: quiver

        enabled: !Theme.springMotionDisabled && !bubble.reduceMotion
        stiffness: Theme.springPreset("default", Theme.currentAnimationBaseDuration).stiffness
        damping: Theme.springPreset("default", Theme.currentAnimationBaseDuration).damping * 0.3 * Math.pow(bubble.thick, 0.66)
        positionEpsilon: 0.004
        velocityEpsilon: 0.05
    }

    NumberAnimation {
        id: send

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.5
        onFinished: bubble.phase = 0
    }

    NumberAnimation {
        id: drink

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 1.3 * Math.pow(bubble.thick, 0.35)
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

        ShaderEffect {
            readonly property size res: Qt.size(width, height)
            readonly property point drop: Qt.point(bubble.cx, height / 2 + bubble.sway)
            // The edge's swell follows the drop late: the neck slants
            readonly property real swellAt: height / 2 + bubble.sway * 0.55
            readonly property point radii: Qt.point(bubble.rx, bubble.ry)
            // The wet of the edge: there as soon as the fingers are, gone last
            readonly property real film: 3 * bubble.sizeScale * bubble.stroke * (bubble.phase === 1 ? Math.min(1, bubble.k * 6) : 1 - bubble.ease(0.7, 1, bubble.u))
            readonly property real bulge: bubble.bulge
            readonly property real spread: bubble.size * 0.8
            // How far the two reach for each other: twice the gap is where they just touch
            readonly property real goo: bubble.hold * (2 * bubble.gap + 4 * bubble.neck)
            readonly property real ripple: bubble.phase === 2 ? bubble.u * height / 2 : 0
            readonly property real rippleHigh: bubble.phase === 2 ? 7 * bubble.sizeScale * bubble.rippleScale * (1 - bubble.u) * Math.min(1, bubble.u * 8) : 0
            readonly property real dpr: Screen.devicePixelRatio
            readonly property real fill: bubble.fillOpacity
            readonly property real line: bubble.meniscus
            readonly property real gloss: bubble.gloss
            readonly property real depth: bubble.relief
            readonly property real lens: bubble.reduceMotion ? 0 : bubble.blurRect.width / 2
            readonly property color tint: bubble.accent
            readonly property color shine: "white"

            anchors.fill: parent
            visible: !bubble.reduceMotion
            opacity: bubble.phase === 2 ? 1 - bubble.ease(0.85, 1, bubble.u) : 1
            fragmentShader: Qt.resolvedUrl("drop.frag.qsb")
        }

        DIcon {
            x: bubble.cx - width / 2
            y: (stage.height - height) / 2 + bubble.sway
            visible: !bubble.reduceMotion
            name: bubble.glyph
            size: bubble.r * 0.92
            color: bubble.ink
            layer.enabled: bubble.full < 1 && visible
            layer.effect: MultiEffect {
                shadowEnabled: true
                shadowColor: bubble.onAccent
                shadowOpacity: 1 - bubble.full
                shadowBlur: 0.3
                blurMax: 8
            }
            opacity: bubble.phase === 1 ? 1 : bubble.phase === 2 ? 1 - bubble.ease(0.3, 0.8, bubble.u) : 1 - bubble.u
        }
    }
}
