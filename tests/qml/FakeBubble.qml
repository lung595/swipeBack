import QtQuick

// A style for blur.test.qml: takes every input ui/Stage.qml binds, and gives back the outputs
// the test sets (a real style's blurRect is never empty while it shows)
Item {
    property real t
    property bool armed
    property bool fromRight
    property bool forward
    property string outcome
    property real drift
    property real sizeScale
    property color tint
    property color onTint
    property real stroke
    property real fillOpacity
    property bool blur
    property bool reduceMotion
    property var tweaks
    property bool live

    property real shown: 0
    property real stageWidth: 80
    property real stageHeight: 0
    property var handles: ["fillOpacity", "blur"]
    property rect blurRect: Qt.rect(10, 20, 40, 40)
    property real blurRadius: 20
}
