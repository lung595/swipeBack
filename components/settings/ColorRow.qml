import QtQuick
import qs.Common
import qs.Services
import qs.DCommon.Widgets
import "SettingHost.js" as SettingHost

// A colour setting, "#rrggbb": a swatch that opens the shell's own colour picker, as DMS's
// ColorSetting does. Not picked yet (""), it is the theme's accent.
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property string defaultValue: ""
    property string value: defaultValue
    // Set once the saved value is read, so the read itself is never written back
    property bool ready: false

    readonly property color shown: value !== "" ? value : Theme.primary

    width: parent.width
    spacing: Theme.spacingS

    Component.onCompleted: Qt.callLater(() => SettingHost.load(root))
    onValueChanged: SettingHost.save(root)

    function pick() {
        const picker = PopoutService.colorPickerModal;
        if (!picker)
            return;
        picker.selectedColor = shown;
        picker.pickerTitle = label;
        picker.onColorSelectedCallback = picked => root.value = picked.toString();
        picker.show();
    }

    SettingLabel {
        width: parent.width
        title: root.label
        description: root.description
        changed: root.ready && root.value !== root.defaultValue
        onReset: root.value = root.defaultValue
    }

    Row {
        spacing: Theme.spacingS

        Rectangle {
            width: 100
            height: 36
            radius: Theme.cornerRadius
            color: root.shown
            border.color: Theme.outlineStrong
            border.width: 2
            activeFocusOnTab: true
            Keys.onSpacePressed: root.pick()
            Keys.onReturnPressed: root.pick()

            MouseArea {
                anchors.fill: parent
                cursorShape: Qt.PointingHandCursor
                onClicked: root.pick()
            }

            FocusRing {
                visible: parent.activeFocus
                border.color: Theme.primary
            }
        }

        StyledText {
            anchors.verticalCenter: parent.verticalCenter
            text: root.value !== "" ? root.value : "The theme's accent"
            font.pixelSize: Theme.fontSizeMedium
            color: Theme.surfaceText
        }
    }
}
