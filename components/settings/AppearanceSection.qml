import QtQuick
import qs.Common
import qs.DCommon.Widgets
import "../../ui/Styles.js" as Styles
import "SettingHost.js" as SettingHost

// The "Appearance" section: the bubble at the screen's edge and its style, then the chosen
// style made one's own: a preview, the knobs every style has, and its own (ui/<id>/Knobs.js).
// The style cards and the knob rows come from ui/Styles.js, so a style or a knob added there
// shows here without a change.
Column {
    id: section

    width: parent.width
    spacing: Theme.spacingL

    // The common knobs and the chosen style's own back to their defaults
    function resetStyle() {
        SettingHost.reset(common);
        for (const c of customize.children) {
            if (c.styleId === style.shown)
                SettingHost.reset(c);
        }
    }

    SwitchRow {
        id: indicator
        settingKey: "indicator"
        label: "Show the bubble"
        description: "The bubble at the screen's edge while the fingers move. The swipe works without it."
        defaultValue: true
    }

    // A saved style since removed is drawn as the first one, as ui/Stage.qml does
    CardChoice {
        id: style
        settingKey: "bubbleStyle"
        visible: indicator.value
        label: "Bubble style"
        description: "How the bubble moves and fills as you swipe."
        options: Styles.STYLES.map(s => ({
                    label: s.label,
                    value: s.id,
                    help: s.help
                }))
        defaultValue: "expressive"
        shown: Styles.style(style.value).id
    }

    Column {
        id: customize

        // The room the pinned preview takes at the top of the view (SettingsPage.reveal)
        readonly property real pinned: preview.height + Theme.spacingL

        width: parent.width
        visible: indicator.value
        spacing: Theme.spacingL

        SettingLabel {
            width: parent.width
            title: "Customize " + Styles.style(style.value).label
            description: "It plays a swipe, and follows two fingers on the touchpad. Nothing goes back while you try it here."
        }

        // The preview's place in the page; pinned, it lies over the rows that scroll under it
        Item {
            width: parent.width
            height: preview.height
            z: 1

            Preview {
                id: preview
                within: customize
            }
        }

        Column {
            id: common

            width: parent.width
            spacing: Theme.spacingL

            ChoiceRow {
                settingKey: "bubbleSize"
                label: "Bubble size"
                options: [
                    {
                        label: "Small",
                        value: "small"
                    },
                    {
                        label: "Normal",
                        value: "normal"
                    },
                    {
                        label: "Large",
                        value: "large"
                    }
                ]
                defaultValue: "normal"
            }

            ChoiceRow {
                id: colour
                settingKey: "bubbleColor"
                label: "Bubble colour"
                options: [
                    {
                        label: "Theme accent",
                        value: "accent"
                    },
                    {
                        label: "Neutral",
                        value: "neutral"
                    },
                    {
                        label: "Custom",
                        value: "custom"
                    }
                ]
                defaultValue: "accent"
            }

            ColorRow {
                settingKey: "bubbleCustomColor"
                visible: colour.value === "custom"
                label: "Custom colour"
                defaultValue: ""
            }

            SliderRow {
                settingKey: "bubbleStroke"
                label: "Line thickness"
                defaultValue: 100
                minimum: 50
                maximum: 250
                step: 10
                unit: "%"
            }

            SliderRow {
                settingKey: "bubbleOpacity"
                label: "Opacity"
                description: "How much of what is behind shows through the bubble."
                defaultValue: 100
                minimum: 20
                maximum: 100
                step: 5
                unit: "%"
            }

            SwitchRow {
                settingKey: "bubbleBlur"
                label: "Blur behind"
                description: Theme.blurLayersActive ? "The compositor blurs what is behind the bubble, like frosted glass. It shows with a lower opacity." : "Needs blur turned on in the shell's own settings, and a compositor that blurs."
                defaultValue: false
            }

            SwitchRow {
                settingKey: "reduceMotion"
                label: "Reduce motion"
                description: "No spring, turn or pop: the bubble slides and fills, nothing more."
                defaultValue: false
            }
        }

        // Every style's rows are built with the page and only shown or hidden, as its sections are
        Repeater {
            model: Styles.STYLES

            delegate: Column {
                id: own

                required property var modelData
                readonly property string styleId: modelData.id

                width: customize.width
                visible: styleId === style.shown && rows.count > 0
                spacing: Theme.spacingL

                Repeater {
                    id: rows

                    model: Styles.knobs(own.styleId)

                    delegate: Loader {
                        id: knob

                        required property var modelData
                        readonly property string key: Styles.knobKey(own.styleId, modelData.key)

                        width: own.width
                        sourceComponent: modelData.kind === "slider" ? slider : modelData.kind === "toggle" ? toggle : cards

                        Component {
                            id: slider

                            SliderRow {
                                settingKey: knob.key
                                label: knob.modelData.label
                                description: knob.modelData.help
                                defaultValue: knob.modelData.default
                                minimum: knob.modelData.min
                                maximum: knob.modelData.max
                                step: knob.modelData.step
                                unit: knob.modelData.unit ?? ""
                            }
                        }
                        Component {
                            id: toggle

                            SwitchRow {
                                settingKey: knob.key
                                label: knob.modelData.label
                                description: knob.modelData.help
                                defaultValue: knob.modelData.default
                            }
                        }
                        // Cards, not a list: a list's popup built late crashed Quickshell in Sands
                        Component {
                            id: cards

                            CardChoice {
                                settingKey: knob.key
                                label: knob.modelData.label
                                description: knob.modelData.help
                                options: knob.modelData.options.map(o => ({
                                            label: o.label,
                                            value: o.value,
                                            help: o.help ?? ""
                                        }))
                                defaultValue: knob.modelData.default
                            }
                        }
                    }
                }
            }
        }

        DButton {
            text: "Reset this style"
            iconName: "restart_alt"
            variant: "outlined"
            onClicked: section.resetStyle()
        }
    }
}
