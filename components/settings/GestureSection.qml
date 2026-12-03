import QtQuick
import qs.Common

// The "Gesture" section: on or off, then how far, how quick and how level a swipe must be,
// then which way goes where. SwipeBack.qml reads every key live.
Column {
    width: parent.width
    spacing: Theme.spacingL

    SwitchRow {
        settingKey: "active"
        label: "Swipe to go back"
        description: "Two fingers to the right go back, to the left forward. The click goes to what is under the pointer, or under the finger on a touchscreen."
        defaultValue: true
    }

    SwitchRow {
        settingKey: "touchpad"
        label: "Touchpad"
        description: "Two fingers across the touchpad."
        defaultValue: true
    }

    SwitchRow {
        settingKey: "touchscreen"
        label: "Touchscreen"
        description: "One finger from the screen's left or right edge toward its middle goes back, as on Android. A strip 5 mm wide at each edge takes the touch, and the mouse there too. The finger needs 40 % of Sensitivity: 12 mm by default."
        defaultValue: true
    }

    SliderRow {
        settingKey: "reachMm"
        label: "Sensitivity"
        description: "How far the fingers travel before it goes back or forward: shorter is more sensitive. A quick flick needs less."
        defaultValue: 30
        minimum: 15
        maximum: 60
        unit: "mm"
    }

    CardChoice {
        settingKey: "flick"
        label: "Quick flicks"
        description: "A quick swipe is a meant one: how little of the length it needs. A slow short swipe never goes."
        options: [
            {
                label: "Off",
                value: "off",
                help: "Only the full length counts"
            },
            {
                label: "Normal",
                value: "normal",
                help: "A quick quarter of the length is enough"
            },
            {
                label: "Strong",
                value: "strong",
                help: "A sixth of it is enough, a little less quick"
            }
        ]
        defaultValue: "normal"
    }

    CardChoice {
        settingKey: "angle"
        label: "How level"
        description: "How sideways a swipe must start. Looser takes slanted swipes, but may fire while you scroll."
        options: [
            {
                label: "Strict",
                value: "strict",
                help: "Within 18° of level"
            },
            {
                label: "Normal",
                value: "normal",
                help: "Within 27° of level"
            },
            {
                label: "Loose",
                value: "loose",
                help: "Within 45°: may fire while you scroll"
            }
        ]
        defaultValue: "normal"
    }

    SwitchRow {
        settingKey: "edgeOnly"
        label: "From the edge only"
        description: "A swipe acts only when it starts at the touchpad's left or right edge, so a sideways scroll from the middle never does."
        defaultValue: false
    }

    SwitchRow {
        settingKey: "invert"
        label: "Swap directions"
        description: "Fingers to the left go back, to the right forward."
        defaultValue: false
    }

    SwitchRow {
        settingKey: "forward"
        label: "Swipe forward too"
        description: "Off: only back, so a stray swipe never goes forward."
        defaultValue: true
    }
}
