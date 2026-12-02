pragma Singleton
import QtQuick

// The few Theme values ui/Stage.qml and ui/Plain.qml read, for tests/qml without DMS
QtObject {
    property bool blurLayersActive: true
    property color primary: "#6750a4"
    property color primaryText: "#ffffff"
    property color surfaceText: "#1c1b1f"
    property color surfaceContainerHighest: "#e6e0e9"
    property color contrastDark: "#000000"
    property color contrastLight: "#ffffff"
    property real spacingS: 8
    property var expressiveDurations: ({ expressiveSlowEffects: 60 })
    function isLightColor(c) {
        return c.hslLightness > 0.5;
    }
}
