import QtQuick
import Quickshell
import Quickshell.Wayland

// A strip a few millimetres wide along one side of one screen, invisible, that takes the
// touchscreen there: one finger from the edge inward is the swipe, Android's way. Android lets
// the app see the touch until it is a swipe, then takes it away (pilferPointers); a Wayland
// client cannot, so the strip keeps every touch that starts on it from the app below. It
// takes the mouse there too: Wayland has one input region for both. Nothing of it is drawn.
PanelWindow {
    id: strip

    // -1 the left edge, +1 the right
    property int side: -1
    // Told each touch: "down", "move", "up" (the lift) or "cancel" (the compositor took it),
    // with the finger's place on the screen, in logical pixels, and the time, in seconds
    signal touched(string phase, real x, real y, real t)

    // Logical pixels per millimetre: Quickshell's physicalPixelDensity is already in Qt's
    // units (1440 px over 280 mm read 5.1 at scale 2)
    readonly property real perMm: Math.max(1, screen?.physicalPixelDensity ?? 4)
    // 5 mm: a finger on a laptop's screen lands less exactly than a thumb on a phone's edge
    readonly property real wide: Math.round(5 * perMm)

    color: "transparent"
    anchors.left: side < 0
    anchors.right: side > 0
    anchors.top: true
    anchors.bottom: true
    implicitWidth: wide

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
    WlrLayershell.namespace: "dms:swipeback-edge"

    // Touch alone: a mouse here is taken from the app below but does nothing. One finger: a
    // second that lands on the strip is not seen.
    MultiPointTouchArea {
        anchors.fill: parent
        mouseEnabled: false
        maximumTouchPoints: 1

        // The strip's own x, past its width once the finger left it: the surface keeps the
        // touch it began with
        function tell(phase, points) {
            const p = points[0];
            if (p)
                strip.touched(phase, strip.side < 0 ? p.x : strip.screen.width - strip.wide + p.x, p.y, Date.now() / 1000);
        }

        onPressed: points => tell("down", points)
        onUpdated: points => tell("move", points)
        onReleased: points => tell("up", points)
        onCanceled: points => tell("cancel", points)
    }
}
