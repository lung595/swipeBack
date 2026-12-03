import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.DCommon.Widgets

// The bubble's own little window at the edge it comes from: there only while a swipe shows,
// nothing of it takes the pointer, and the compositor blurs behind it where the style asks
PanelWindow {
    id: edge

    property alias gesture: bubble.gesture
    property alias pluginData: bubble.pluginData
    property alias stage: bubble
    // Off: it never shows, whatever the fingers do
    property bool on: true
    // Where on the screen a finger from its edge came down (logical px): the bubble stands
    // there, as Android's arrow does. NaN, two fingers on the touchpad: the middle of the edge.
    property real atY: NaN
    readonly property bool pinned: !isNaN(atY)
    readonly property real tall: screen?.height ?? 0
    // A style that asks for no height draws in the middle of what it has: a stretch around
    // the finger, as tall as the screen allows on both sides of it, a third of it at least
    readonly property real span: bubble.stageHeight > 0 ? bubble.stageHeight : Math.min(tall, Math.max(tall / 3, 2 * Math.min(atY, tall - atY)))

    visible: on && bubble.shown
    color: "transparent"
    anchors.left: !bubble.fromRight
    anchors.right: bubble.fromRight
    // A style that asks for no height has the whole edge
    anchors.top: pinned || !(bubble.stageHeight > 0)
    anchors.bottom: !pinned && !(bubble.stageHeight > 0)
    implicitWidth: bubble.stageWidth
    implicitHeight: pinned ? span : bubble.stageHeight > 0 ? bubble.stageHeight : 1
    margins.top: pinned ? Math.round(Math.max(0, Math.min(tall - span, atY - span / 2))) || 0 : 0
    mask: Region {}

    WlrLayershell.layer: WlrLayer.Overlay
    WlrLayershell.exclusiveZone: -1
    WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

    Stage {
        id: bubble

        anchors.fill: parent
    }

    WindowBlur {
        targetWindow: edge
        blurEnabled: bubble.blurRect.width > 0
        blurX: bubble.blurRect.x
        blurY: bubble.blurRect.y
        blurWidth: bubble.blurRect.width
        blurHeight: bubble.blurRect.height
        blurRadius: bubble.blurRadius
    }
}
