import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Widgets as Shell
import ".."

// Two fingers across the touchpad (SwipeBack.qml; copied from Shelf, same author): the bubble comes in from the
// screen's edge with the fingers, as Firefox's and Android's predictive back. Its ring fills
// with the way gone; past the end it turns into a primary cookie with a little pop, and a
// release then goes back or forward. Let go short and it slides out, nothing done.
// Every bubble style takes the inputs down to armed and gives shown, stageWidth, stageHeight,
// handles, blurRect and blurRadius (ui/Stage.qml binds them); this one is "expressive".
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
    // The colour of what stands out and of what is drawn on it: the theme's accent, its
    // greys or the user's own colour, resolved by ui/Stage.qml
    property color tint: Theme.primary
    property color onTint: Theme.primaryText
    // How thick the lines are, 1 as designed (0.5 to 2.5)
    property real stroke: 1
    // How opaque the fill is, 0.2 to 1: the shape alone, the ring and the arrow stay whole
    property real fillOpacity: 1
    // The compositor blurs behind the bubble, within blurRect
    property bool blur: false
    // This style's own knobs (Knobs.js), { key: value }, every key there under ui/Stage.qml
    property var tweaks: ({})
    // No slide, turn or pop: it stands at its edge, fades and fills, as ui/Plain.qml does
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
    readonly property color accent: tint
    // The overlay window it asks for at its edge: room to come in and to follow the drift
    readonly property real stageWidth: size * 1.5 + Theme.spacingS
    readonly property real stageHeight: size * 4
    // Both common knobs are drawn here: the opacity on the shape alone, the blur within it
    readonly property var handles: ["fillOpacity", "blur"]
    // The blur's edge is hard and never fades: a disc inside the shape's hollows, a little
    // in from its edge, closing as the bubble fades
    readonly property real hollow: Math.min(...shape.toProfile)
    readonly property real blurRadius: Math.floor(Math.max(0, (0.5 + (hollow - 0.5) * shape.clampedProgress) * size * shape.scale - 1.5) * holder.opacity)
    readonly property rect blurRect: blurRadius < 2 ? Qt.rect(0, 0, 0, 0) : Qt.rect(Math.round(holder.x + size / 2) - blurRadius, Math.round(holder.y + size / 2) - blurRadius, blurRadius * 2, blurRadius * 2)

    anchors.fill: parent

    // 0 to 1 on screen: where the fingers have it while they are on, then `leave` takes it out
    property real shown: 0
    readonly property real reached: 1 - Math.pow(1 - Math.min(1, t), 2)

    onTChanged: if (live)
        kept = t
    onReachedChanged: if (live)
        shown = reached
    // Not a Behavior switched on by live: its switch and the value it guards change at once,
    // in no told order, and the exit was lost
    onLiveChanged: {
        leave.stop();
        if (live)
            shown = reached;
        else
            leave.start();
    }

    NumberAnimation {
        id: leave

        target: bubble
        property: "shown"
        to: 0
        duration: bubble.reduceMotion ? Theme.expressiveDurations.expressiveEffects : Theme.expressiveDurations.expressiveDefaultSpatial
        easing.type: Easing.BezierSpline
        easing.bezierCurve: bubble.reduceMotion ? Theme.expressiveCurves.expressiveEffects : Theme.expressiveCurves.expressiveDefaultSpatial
    }

    Item {
        id: holder

        // In from its edge with the fingers, a little slower than they go
        readonly property real inWay: (bubble.reduceMotion ? 1 : bubble.shown) * (bubble.size + Theme.spacingS)

        width: bubble.size
        height: bubble.size
        x: bubble.fromRight ? parent.width - inWay : -bubble.size + inWay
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
            toShape: bubble.tweaks.shape
            // The shape shows its scallops only at the end, so the turn says "it will go"
            progress: bubble.reduceMotion ? 0 : bubble.lit ? 1 : Math.pow(Math.min(1, bubble.k), 3) * 0.35
            color: bubble.lit ? bubble.accent : Theme.surfaceContainerHighest
            opacity: bubble.fillOpacity
            rotation: bubble.reduceMotion ? 0 : (Math.min(1, bubble.k) + (bubble.lit ? 0.5 : 0)) * bubble.tweaks.turn
            scale: bubble.reduceMotion ? 1 : bubble.lit ? 1 + 0.08 * bubble.tweaks.pop / 100 : 0.7 + 0.3 * Math.min(1, bubble.k)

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
            // A thicker line grows as much outwards as inwards, off the arrow
            width: Math.min(bubble.size, bubble.size * 0.86 + strokeWidth - 1.5)
            height: width
            strokeWidth: 1.5 * bubble.stroke
            value: Math.min(1, bubble.k)
            animated: !bubble.reduceMotion
            ringColor: bubble.tint
            visible: bubble.tweaks.ring
            opacity: bubble.lit ? 0 : 1

            Behavior on opacity {
                Motion.Effect {}
            }
        }

        DIcon {
            anchors.centerIn: parent
            name: bubble.forward ? "arrow_forward" : "arrow_back"
            size: Theme.iconSizeSmall * bubble.sizeScale
            weight: Math.max(200, Math.min(700, Math.round(400 * bubble.stroke)))
            // On a fill mostly seen through, the colour made to be read on the tint no longer is
            color: bubble.lit && bubble.fillOpacity >= 0.5 ? bubble.onTint : Theme.surfaceText

            Behavior on color {
                Motion.Tint {}
            }
        }
    }
}
