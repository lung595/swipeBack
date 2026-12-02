import QtQuick
import qs.Common
import "../../ui/Styles.js" as Styles

// The "Appearance" section: the bubble at the screen's edge, then motion. The style cards come
// from ui/Styles.js, so a style added there shows here without a change.
Column {
    width: parent.width
    spacing: Theme.spacingL

    SwitchRow {
        id: indicator
        settingKey: "indicator"
        label: "Show the bubble"
        description: "The bubble at the screen's edge while the fingers move. The swipe works without it."
        defaultValue: true
    }

    // A saved style since removed is drawn as the first one, as SwipeBack.qml does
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

    ChoiceRow {
        settingKey: "bubbleSize"
        visible: indicator.value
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
        settingKey: "bubbleColor"
        visible: indicator.value
        label: "Bubble colour"
        options: [
            {
                label: "Theme accent",
                value: "accent"
            },
            {
                label: "Neutral",
                value: "neutral"
            }
        ]
        defaultValue: "accent"
    }

    SwitchRow {
        settingKey: "reduceMotion"
        label: "Reduce motion"
        description: "No spring, turn or pop: the bubble slides and fills, nothing more."
        defaultValue: false
    }
}
