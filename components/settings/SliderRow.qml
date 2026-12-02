import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "SettingHost.js" as SettingHost

// A number setting: title and description on top, DMS's slider below at full width.
Column {
    id: root

    required property string settingKey
    required property string label
    property string description: ""
    property int defaultValue: 0
    property int value: defaultValue
    property int minimum: 0
    property int maximum: 100
    property int step: 1
    property string unit: ""
    // Set once the saved value is read, so the read itself is never written back
    property bool ready: false

    width: parent.width
    spacing: Theme.spacingS

    Component.onCompleted: Qt.callLater(() => SettingHost.load(root))
    onValueChanged: SettingHost.save(root)

    SettingLabel {
        width: parent.width
        title: root.label
        description: root.description
        changed: root.ready && root.value !== root.defaultValue
        onReset: root.value = root.defaultValue
    }

    DSlider {
        width: parent.width
        upDownKeysStep: false
        wheelEnabled: false
        value: root.value
        minimum: root.minimum
        maximum: root.maximum
        step: root.step
        unit: root.unit
        onSliderValueChanged: newValue => root.value = newValue
    }
}
