import QtQuick
import QtQuick.Particles
import qs.Common
import qs.DCommon.Widgets
import ".."

// Two fingers across the touchpad (SwipeBack.qml): light. The screen's edge glows where the
// fingers draw an orb out of it, sparks trailing back to the edge (glow.frag and a few
// particles). Once a release would act the whole edge is lit and a ring leaves the orb. A
// release that acts bursts it: sparks, a ring, and a brightness that runs out along the
// edge to both ends; one that does not, and the light sinks back and dims.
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
    // The window it needs at its edge: its whole height, and the burst's ring across
    readonly property real stageWidth: Math.ceil(pull * 1.4 + size * (1 + 3 * spread))
    readonly property real stageHeight: 0
    // The knobs this style draws itself, of "fillOpacity" and "blur"; ui/Stage.qml does the
    // others plainly (all of it fades as one, the blur is behind all it draws)
    readonly property var handles: ["fillOpacity", "blur"]
    // The round rectangle to blur behind once "blur" is handled here, in this item's own
    // coordinates as drawn (mirrored too, if the style mirrors); no width: none. It never
    // fades: shrink it as the bubble leaves.
    readonly property rect blurRect: Qt.rect(fromRight ? width - spot.x - spot.width : spot.x, spot.y, spot.width, spot.height)
    readonly property real blurRadius: spot.width / 2
    // Behind the orb alone, a pixel inside its rim; none once the fill hides it or the orb has gone
    readonly property real veil: !blur || fillOpacity > 0.97 || phase === 0 ? 0 : core - 1
    // As drawn for the left edge
    readonly property rect spot: reduceMotion ? plain.blurRect : veil > 1 ? Qt.rect(cx - veil, height / 2 + sway - veil, veil * 2, veil * 2) : Qt.rect(0, 0, 0, 0)

    readonly property color accent: tint
    // The arrow is on the orb, lighter than the tint onTint is made for: black or white where that would not read
    readonly property color onAccent: Theme.isLightColor(hot) !== Theme.isLightColor(onTint) ? onTint : Theme.isLightColor(hot) ? Theme.contrastDark : Theme.contrastLight
    // It follows the fingers up and down a little: at most this far
    readonly property real sway: drift * size * 0.9
    // Drawn for the left edge and mirrored for the right one: the arrow is told the other way there
    readonly property string glyph: forward !== fromRight ? "arrow_forward" : "arrow_back"

    // The light's own colour at its brightest; on a light theme the accent is the dark one already
    readonly property color hot: Theme.isLightMode ? accent : Qt.tint(accent, Qt.rgba(1, 1, 1, 0.5))
    // How light the tint is: glow.frag adds a light one to what is behind, where it deepens as it thins
    readonly property real pale: ease(0.35, 0.75, 0.2126 * accent.r + 0.7152 * accent.g + 0.0722 * accent.b)
    readonly property color deep: Qt.rgba(accent.r * (1 - pale * (1 - accent.r)), accent.g * (1 - pale * (1 - accent.g)), accent.b * (1 - pale * (1 - accent.b)), 1)
    // This style's own knobs, 1 as designed
    readonly property real glow: (tweaks.glow ?? 100) / 100
    readonly property real spread: 0.5 + (tweaks.burst ?? 100) / 200
    readonly property real reach: (tweaks.reach ?? 100) / 100
    // The orb's core
    readonly property real size: Math.round(Theme.buttonHeightM * 0.64 * sizeScale)
    // The way one reach of the fingers is on screen
    readonly property real pull: Theme.buttonHeightM * 1.5 * sizeScale

    // The way gone, kept as the fingers left it while the light goes
    property real kept: 0
    readonly property real k: live ? t : kept
    readonly property real near: Math.min(1, k)
    // 0 away, 1 with the fingers, 2 burst (it acted), 3 dimming (it did not)
    property int phase: 0
    readonly property bool lit: phase === 1 ? armed : phase === 2
    // The exit's clock, 0 to 1
    property real u: 0
    // Out of sight behind the edge
    readonly property real away: -size * 0.7
    // Light has no weight: it is where the fingers are
    readonly property real cx: {
        const here = away + (pull - away) * (k <= 1 ? k : 1 + 0.35 * (1 - 1 / (1 + (k - 1) * 1.5)));
        return phase === 3 ? here + (away - here) * u * u : here;
    }
    // The ring that leaves the orb as it lights, 0 to 1
    property real flare: 1
    // The share of the whole edge that is lit, and how far in the glow goes
    property real whole: lit ? 0.5 : 0
    property real depth: (lit ? 34 : 14 + 14 * near) * sizeScale * reach
    // The halo keeps clear of the core it is around
    property real halo: size * (lit ? 1.5 : 0.85 + 0.35 * near) * (0.5 + reach / 2)
    readonly property real core: phase === 2 ? size / 2 * (1 - ease(0, 0.22, u)) : size / 2 * (0.7 + 0.3 * Math.min(1, k * 2)) * (phase === 3 ? 1 - 0.5 * u : 1)

    function ease(a, b, x) {
        const y = Math.max(0, Math.min(1, (x - a) / (b - a)));
        return y * y * (3 - 2 * y);
    }

    onTChanged: if (live)
        kept = t
    onLitChanged: if (lit && phase === 1)
        flash.restart()
    onLiveChanged: {
        blast.stop();
        dim.stop();
        if (reduceMotion) {
            phase = 0;
            return;
        }
        if (live) {
            phase = 1;
            return;
        }
        leave();
    }
    // SwipeBack.qml tells the outcome just after the fingers leave: it may still be to come
    onOutcomeChanged: if (!live && phase === 3)
        leave()

    function leave() {
        blast.stop();
        dim.stop();
        u = 0;
        if (outcome === "back" || outcome === "forward") {
            phase = 2;
            if (!Theme.springMotionDisabled) {
                burst.burst(Math.round(22 * (tweaks.burst ?? 100) / 50));
                rim.burst(Math.round(23 * (tweaks.burst ?? 100) / 50));
            }
            blast.start();
        } else {
            phase = 3;
            dim.start();
        }
    }

    Behavior on whole {
        Motion.Effect {}
    }
    Behavior on depth {
        Motion.Effect {}
    }
    Behavior on halo {
        Motion.Spatial {}
    }

    NumberAnimation {
        id: flash

        target: bubble
        property: "flare"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial
        easing.type: Easing.OutCubic
    }

    // As long as its sparks live
    NumberAnimation {
        id: blast

        target: bubble
        property: "u"
        from: 0
        to: 1
        duration: Theme.expressiveDurations.expressiveSlowSpatial * 2.2
        easing.type: Easing.OutQuad
        onFinished: bubble.phase = 0
    }

    NumberAnimation {
        id: dim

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

        ShaderEffect {
            readonly property size res: Qt.size(width, height)
            readonly property point orb: Qt.point(bubble.cx, height / 2 + bubble.sway)
            readonly property real litAt: height / 2 + bubble.sway
            readonly property real edge: bubble.glow * (bubble.phase === 1 ? (bubble.lit ? 0.95 : 0.75) * Math.min(1, bubble.k * 3) : bubble.phase === 2 ? 0.95 * (1 - bubble.u) : 0.75 * bubble.near * (1 - bubble.u))
            readonly property real depth: bubble.depth
            readonly property real reach: bubble.size * (1.4 + 3.2 * bubble.near) * bubble.reach
            readonly property real whole: bubble.whole
            readonly property real core: bubble.core
            readonly property real halo: bubble.halo * (bubble.phase === 2 ? 1 + 0.9 * bubble.u : 1)
            readonly property real haloLit: bubble.glow * (bubble.phase === 2 ? 0.9 * Math.pow(1 - bubble.u, 3) : (bubble.lit ? 0.8 : 0.5) * (bubble.phase === 3 ? 1 - bubble.u : 1))
            readonly property real ring: bubble.phase === 2 ? bubble.size * (0.5 + 3 * bubble.spread * bubble.u) : bubble.size * (0.5 + 1.5 * bubble.flare)
            readonly property real ringLit: bubble.phase === 2 ? 0.9 * (1 - bubble.u) : bubble.phase === 1 ? 0.8 * (1 - bubble.flare) : 0
            readonly property real run: bubble.phase === 2 ? bubble.u * height / 2 : 0
            readonly property real runLit: bubble.glow * (bubble.phase === 2 ? (1 - bubble.u) * Math.min(1, bubble.u * 6) : 0)
            readonly property real dpr: Screen.devicePixelRatio
            readonly property real line: bubble.stroke
            readonly property real rim: Math.max(1.5, 2 * bubble.stroke)
            readonly property real fill: bubble.fillOpacity
            readonly property real pale: bubble.pale
            readonly property color tint: bubble.deep
            readonly property color hot: bubble.hot

            anchors.fill: parent
            visible: !bubble.reduceMotion
            fragmentShader: Qt.resolvedUrl("glow.frag.qsb")
        }

        ParticleSystem {
            id: sparks

            running: bubble.shown && !bubble.reduceMotion
        }

        ImageParticle {
            system: sparks
            source: "qrc:///particleresources/glowdot.png"
            color: bubble.hot
            colorVariation: 0.12
            alpha: 0.9
            opacity: bubble.fillOpacity
        }

        // What the orb sheds as it goes: it drifts back to the edge
        Emitter {
            system: sparks
            enabled: bubble.phase === 1 && bubble.k > 0.1 && emitRate > 0 && !Theme.springMotionDisabled
            x: bubble.cx - 3
            y: stage.height / 2 + bubble.sway - 3
            width: 6
            height: 6
            emitRate: (bubble.lit ? 2 : 0.9) * (bubble.tweaks.sparks ?? 100)
            lifeSpan: Theme.expressiveDurations.expressiveSlowSpatial * 0.013 * (bubble.tweaks.trail ?? 100)
            lifeSpanVariation: lifeSpan * 0.4
            size: 11 * bubble.sizeScale
            sizeVariation: 5 * bubble.sizeScale
            endSize: 1
            velocity: AngleDirection {
                angle: 180
                angleVariation: 42
                magnitude: 120 * bubble.sizeScale
                magnitudeVariation: 60 * bubble.sizeScale
            }
        }

        // The burst, mostly on into the screen
        Emitter {
            id: burst

            system: sparks
            enabled: false
            x: bubble.cx
            y: stage.height / 2 + bubble.sway
            lifeSpan: Theme.expressiveDurations.expressiveSlowSpatial * 1.7
            lifeSpanVariation: lifeSpan * 0.4
            size: 12 * bubble.sizeScale
            sizeVariation: 5 * bubble.sizeScale
            endSize: 1
            velocity: AngleDirection {
                angle: 0
                angleVariation: 125
                magnitude: 240 * bubble.sizeScale * bubble.spread
                magnitudeVariation: 170 * bubble.sizeScale * bubble.spread
            }
        }

        // And the edge sparkles from end to end
        Emitter {
            id: rim

            system: sparks
            enabled: false
            width: 3
            height: stage.height
            lifeSpan: Theme.expressiveDurations.expressiveSlowSpatial * 1.9
            lifeSpanVariation: lifeSpan * 0.4
            size: 7 * bubble.sizeScale
            sizeVariation: 3 * bubble.sizeScale
            endSize: 1
            velocity: AngleDirection {
                angle: 0
                angleVariation: 55
                magnitude: 50 * bubble.sizeScale
                magnitudeVariation: 35 * bubble.sizeScale
            }
        }

        DIcon {
            x: bubble.cx - width / 2
            y: (stage.height - height) / 2 + bubble.sway
            visible: !bubble.reduceMotion
            name: bubble.glyph
            size: bubble.size * 0.56
            color: bubble.onAccent
            opacity: bubble.phase === 1 ? Math.min(1, bubble.k * 4) : bubble.phase === 2 ? 1 - bubble.ease(0, 0.18, bubble.u) : 1 - bubble.u
        }
    }
}
