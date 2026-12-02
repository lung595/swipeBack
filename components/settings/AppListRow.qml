import QtQuick
import Quickshell.Wayland
import qs.Common
import qs.DCommon.Widgets
import "SettingHost.js" as SettingHost
import "AppList.js" as AppList

// An app list, app ids between commas: the text to edit, then the open windows' apps it does
// not cover yet, each one press away from it (an app id is hard to guess, a window is there)
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property string placeholder: ""
    property string defaultValue: ""
    property string value: defaultValue
    // Set once the saved value is read, so the read itself is never written back
    property bool ready: false

    readonly property var offers: AppList.offers(ToplevelManager.toplevels.values.map(t => t.appId), value)

    width: parent.width
    spacing: Theme.spacingS

    Component.onCompleted: Qt.callLater(() => {
        SettingHost.load(root);
        field.text = root.value;
    })
    onValueChanged: {
        SettingHost.save(root);
        if (field.text !== value)
            field.text = value;
    }

    SettingLabel {
        width: parent.width
        title: root.label
        description: root.description
        changed: root.ready && root.value !== root.defaultValue
        onReset: root.value = root.defaultValue
    }

    // Saved when the field is left, not on every key
    DTextField {
        id: field
        width: parent.width
        placeholderText: root.placeholder
        onEditingFinished: root.value = text
        onFocusStateChanged: hasFocus => {
            if (!hasFocus)
                root.value = text;
        }
    }

    StyledText {
        width: parent.width
        visible: root.offers.length > 0
        text: "Open apps, one press adds them:"
        font.pixelSize: Theme.fontSizeSmall
        color: Theme.surfaceVariantText
        wrapMode: Text.WordWrap
    }

    Flow {
        width: parent.width
        spacing: Theme.spacingS
        visible: root.offers.length > 0

        Repeater {
            model: root.offers

            delegate: DButton {
                required property string modelData
                text: modelData
                iconName: "add"
                variant: "tonal"
                buttonHeight: Theme.buttonHeightXS
                onClicked: root.value = AppList.add(root.value, modelData)
            }
        }
    }
}
