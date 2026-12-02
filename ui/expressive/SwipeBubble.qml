import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml; copied from Shelf, same author): the bubble comes in from the
// screen's edge with the fingers, as Firefox's and Android's predictive back. Its ring fills
// with the way gone; past the end it turns into a primary cookie with a little pop, and a
// release then goes back or forward. Let go short and it slides out, nothing done.
// Every bubble style takes the inputs down to reduceMotion; this one is "expressive".
Item {
    id: bubble

    // How far the fingers went, the reach being 1 (past it, a release acts)
    property real t: 0
    // The fingers are on: it follows them as they are, else it eases out
    property bool live: false
    // It comes in from the right edge (the fingers go left), else from the left one
    property bool fromRight: false
    // The swipe would go forward, else back: the arrow
    property bool forward: false
    // "" while the fingers are on, then how they left: "back", "forward" or "none". A quick
    // flick acts short of the reach.
    property string outcome: ""
    // Small 0.8, normal 1, large 1.3
    property real sizeScale: 1
    // The theme's neutral colours in place of its accent
    property bool neutral: false
    // No spring, turn or pop: the bubble slides and fills, nothing more
    property bool reduceMotion: false
    // How far the fingers wandered up (-) or down (+) since the swipe began, -1..1: a light
    // follow, as libinput keeps the swipe itself level
    property real drift: 0

    // The way gone, kept as the fingers left it while the bubble goes
    property real kept: 0
    readonly property real k: live ? t : kept
    // A release now would act (the daemon knows of quick flicks); the reach alone if unbound
    property bool armed: t >= 1
    // The armed look: while the fingers are on, armed; once they left, the swipe went
    readonly property bool lit: live ? armed : outcome === "back" || outcome === "forward"
    // Half a button: a hint at the edge, as Firefox's 24 to 40 px circle
    readonly property real size: Theme.buttonHeightM * 0.58 * sizeScale
    readonly property color accent: neutral ? Theme.inverseSurface : Theme.primary
    // The overlay window it asks for at its edge: room to come in and to follow the drift
    readonly property real stageWidth: size * 1.5 + Theme.spacingS
    readonly property real stageHeight: size * 4

    anchors.fill: parent

    // 0 to 1 on screen; eased when the fingers leave, to the spot they left it at while on
    property real shown: live ? 1 - Math.pow(1 - Math.min(1, t), 2) : 0

    onTChanged: if (live)
        kept = t
    Behavior on shown {
        enabled: !bubble.live
        NumberAnimation {
            duration: bubble.reduceMotion ? Theme.expressiveDurations.expressiveEffects : Theme.expressiveDurations.expressiveDefaultSpatial
            easing.type: Easing.BezierSpline
            easing.bezierCurve: bubble.reduceMotion ? Theme.expressiveCurves.expressiveEffects : Theme.expressiveCurves.expressiveDefaultSpatial
        }
    }

    Item {
        width: bubble.size
        height: bubble.size
        // In from its edge with the fingers, a little slower than they go
        x: bubble.fromRight ? parent.width - bubble.shown * (bubble.size + Theme.spacingS) : -bubble.size + bubble.shown * (bubble.size + Theme.spacingS)
        anchors.verticalCenter: parent.verticalCenter
        anchors.verticalCenterOffset: bubble.drift * bubble.size
        visible: bubble.shown > 0.01
        opacity: Math.min(1, bubble.shown * 2.5)

        Shell.MorphShape {
            id: shape

            anchors.centerIn: parent
            width: bubble.size
            height: width
            fromShape: "circle"
            toShape: "cookie9"
            // The cookie shows its scallops only at the end, so the turn says "it will go"
            progress: bubble.reduceMotion ? 0 : bubble.lit ? 1 : Math.pow(Math.min(1, bubble.k), 3) * 0.35
            color: bubble.lit ? bubble.accent : Theme.surfaceContainerHighest
            rotation: bubble.reduceMotion ? 0 : Math.min(1, bubble.k) * 40 + (bubble.lit ? 20 : 0)
            scale: bubble.reduceMotion ? 1 : bubble.lit ? 1.08 : 0.7 + 0.3 * Math.min(1, bubble.k)

            Behavior on progress {
                enabled: !bubble.reduceMotion
                Motion.Spatial {}
            }
            Behavior on color {
                Motion.Tint {}
            }
            Behavior on rotation {
                enabled: !bubble.reduceMotion
                Motion.Spatial {}
            }
            Behavior on scale {
                enabled: !bubble.reduceMotion
                Motion.Spatial {}
            }
        }

        DRingGauge {
            anchors.centerIn: parent
            width: bubble.size * 0.86
            height: width
            strokeWidth: 1.5
            value: Math.min(1, bubble.k)
            ringColor: bubble.neutral ? Theme.surfaceText : Theme.primary
            opacity: bubble.lit ? 0 : 1

            Behavior on opacity {
                Motion.Effect {}
            }
        }

        DIcon {
            anchors.centerIn: parent
            name: bubble.forward ? "arrow_forward" : "arrow_back"
            size: Theme.iconSizeSmall * bubble.sizeScale
            color: bubble.lit ? (bubble.neutral ? Theme.inverseOnSurface : Theme.primaryText) : Theme.surfaceText

            Behavior on color {
                Motion.Tint {}
            }
        }
    }
}
