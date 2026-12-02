import QtQuick
import qs.Common
import qs.DCommon.Widgets

// The bubble with motion reduced (the same file in every style): it stands at its edge and
// only fades, its ring filling with the way gone, its disc filling once a release would act
Item {
    id: plain

    // The way gone in reaches, the fingers on, a release acts (or did), the arrow, the colours
    property real k: 0
    property bool on: false
    property bool hot: false
    property string glyph: "arrow_back"
    property real size: 40
    property color accent: Theme.primary
    property color onAccent: Theme.primaryText
    // The common knobs, for a style that handles them: line thickness, how opaque the disc is
    property real stroke: 1
    property real fill: 1
    readonly property bool busy: opacity > 0.01
    // The disc to blur behind, in the parent's coordinates: a style that handles blur passes it
    // on while reduced; empty once nearly gone
    readonly property real blurRadius: opacity > 0.5 ? size / 2 - 1.5 : 0
    readonly property rect blurRect: blurRadius > 0 ? Qt.rect(x + 1.5, y + 1.5, size - 3, size - 3) : Qt.rect(0, 0, 0, 0)

    x: Theme.spacingS
    y: (parent.height - height) / 2
    width: size
    height: size
    opacity: 0

    // Written, not bound: a Behavior switched by `on` misses the change that `on` itself causes,
    // and the bubble would vanish at once instead of fading
    onKChanged: if (on)
        opacity = Math.min(1, k * 4)
    onOnChanged: {
        if (on) {
            fade.stop();
            opacity = Math.min(1, k * 4);
        } else {
            fade.restart();
        }
    }

    NumberAnimation {
        id: fade

        target: plain
        property: "opacity"
        to: 0
        duration: Theme.expressiveDurations.expressiveSlowEffects
    }

    Rectangle {
        readonly property color base: plain.hot ? plain.accent : Theme.surfaceContainerHighest

        anchors.fill: parent
        radius: width / 2
        color: Qt.rgba(base.r, base.g, base.b, plain.fill)
        // A see-through disc gets a firmer rim, over the blur's hard edge
        border.width: plain.fill < 1 ? Math.max(2, 2 * plain.stroke) : 0
        border.color: Qt.rgba(base.r, base.g, base.b, 1 - (1 - plain.fill) / 2)
    }

    DRingGauge {
        anchors.centerIn: parent
        width: plain.size * 0.86
        height: width
        strokeWidth: 2 * plain.stroke
        value: Math.min(1, plain.k)
        animated: false
        ringColor: plain.accent
        trackColor: "transparent"
        visible: !plain.hot
    }

    DIcon {
        anchors.centerIn: parent
        name: plain.glyph
        size: plain.size * 0.45
        // onAccent is made for the solid disc: on a see-through one the arrow keeps the text colour
        color: plain.hot && plain.fill >= 0.5 ? plain.onAccent : Theme.surfaceText
    }
}
