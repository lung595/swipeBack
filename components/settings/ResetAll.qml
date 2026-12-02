import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "SettingHost.js" as SettingHost

// The "Reset everything" row: every setting of the page back to its default, each style's own
// knobs too, after a second press that says so
Column {
    id: root

    // Found by search under this key
    readonly property string settingKey: "resetAll"
    property bool asking: false

    width: parent ? parent.width : 0
    spacing: Theme.spacingS

    SettingLabel {
        width: parent.width
        title: "Reset everything"
        description: root.asking ? "Every setting returns to its default, your app lists too. This cannot be undone." : "Every setting back to its default: the gesture, the apps, the bubble and each style's own."
    }

    Flow {
        width: parent.width
        spacing: Theme.spacingS

        DButton {
            text: root.asking ? "Yes, reset everything" : "Reset everything"
            iconName: "restart_alt"
            variant: root.asking ? "filled" : "outlined"
            danger: true
            onClicked: {
                // Every row of every section is built with the page, the hidden ones too
                if (root.asking)
                    SettingHost.reset(SettingHost.find(root));
                root.asking = !root.asking;
            }
        }

        DButton {
            visible: root.asking
            text: "Cancel"
            variant: "text"
            onClicked: root.asking = false
        }
    }

    // A question left open must not wait for a stray press
    Timer {
        running: root.asking
        interval: 10000
        onTriggered: root.asking = false
    }
}
