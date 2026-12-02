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

    visible: on && bubble.shown
    color: "transparent"
    anchors.left: !bubble.fromRight
    anchors.right: bubble.fromRight
    // A style that asks for no height has the whole edge
    anchors.top: !(bubble.stageHeight > 0)
    anchors.bottom: !(bubble.stageHeight > 0)
    implicitWidth: bubble.stageWidth
    implicitHeight: bubble.stageHeight > 0 ? bubble.stageHeight : 1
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
