import QtQuick
import qs.Common

// The "Apps" section: where the swipe works (all apps but some, or only some), then what it
// does there. The focused window decides, as Wayland tells no one which is under the pointer.
Column {
    width: parent.width
    spacing: Theme.spacingL

    CardChoice {
        id: mode
        settingKey: "appMode"
        label: "Where it works"
        description: "Decided by the focused window."
        options: [
            {
                label: "All apps",
                value: "all",
                help: "But the ones left alone below"
            },
            {
                label: "Only chosen apps",
                value: "only",
                help: "The apps you list, nowhere else"
            }
        ]
        defaultValue: "all"
    }

    AppListRow {
        settingKey: "excluded"
        visible: mode.value !== "only"
        label: "Apps left alone"
        description: "App ids, or parts of one, between commas. Browsers with a swipe of their own would go back twice: Firefox, LibreWolf, Zen, Floorp and Waterfox are left alone from the start."
        placeholder: "firefox, gimp"
        defaultValue: "firefox, librewolf, zen, floorp, waterfox"
    }

    AppListRow {
        settingKey: "onlyApps"
        visible: mode.value === "only"
        label: "Only in these apps"
        description: "App ids, or parts of one, between commas. Shell panels are not apps: the swipe stays off there."
        placeholder: "files, nautilus"
        defaultValue: ""
    }

    SwitchRow {
        settingKey: "pauseFullscreen"
        label: "Pause in fullscreen"
        description: "Nothing happens while the focused window is fullscreen: a game may use the side buttons."
        defaultValue: true
    }

    CardChoice {
        settingKey: "action"
        label: "Action"
        description: "What a swipe presses."
        options: [
            {
                label: "Side buttons",
                value: "buttons",
                help: "The mouse's back and forward buttons, to what is under the pointer"
            },
            {
                label: "Alt+arrows",
                value: "keys",
                help: "Alt+Left and Alt+Right, to the focused window, for apps that ignore the side buttons"
            }
        ]
        defaultValue: "buttons"
    }
}
