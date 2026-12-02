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
    readonly property bool busy: opacity > 0.01

    x: Theme.spacingS
    y: (parent.height - height) / 2
    width: size
    height: size
    opacity: on ? Math.min(1, k * 4) : 0

    Behavior on opacity {
        enabled: !plain.on

        NumberAnimation {
            duration: Theme.expressiveDurations.expressiveSlowEffects
        }
    }

    Rectangle {
        anchors.fill: parent
        radius: width / 2
        color: plain.hot ? plain.accent : Theme.surfaceContainerHighest
    }

    DRingGauge {
        anchors.centerIn: parent
        width: plain.size * 0.86
        height: width
        strokeWidth: 2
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
        color: plain.hot ? plain.onAccent : Theme.surfaceText
    }
}
