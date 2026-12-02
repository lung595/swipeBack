import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins

// Swipe Back's settings. The keys and defaults are the ones SwipeBack.qml reads.
PluginSettings {
    id: root

    pluginId: "swipeBack"

    readonly property var daemon: pluginService?.pluginDaemonInstances?.[pluginId] ?? null

    // The one thing the plugin cannot do itself: the touchpad is root's to read
    StyledText {
        width: parent.width
        visible: root.daemon !== null && root.daemon.active && !root.daemon.touchpad
        wrapMode: Text.Wrap
        color: Theme.error
        font.pixelSize: Theme.fontSizeSmall
        text: "No touchpad can be read. Allow it once, as root, then restart the shell:\n\n"
            + "echo 'ACTION!=\"remove\", SUBSYSTEM==\"input\", KERNEL==\"event*\", ENV{ID_INPUT_TOUCHPAD}==\"1\", TAG+=\"uaccess\"' | sudo tee /etc/udev/rules.d/70-touchpad-uaccess.rules\n"
            + "sudo udevadm control --reload && sudo udevadm trigger -s input -c change"
    }

    ToggleSetting {
        settingKey: "active"
        label: "Swipe to go back"
        description: "Two fingers to the right go back, to the left forward. The click goes to what is under the pointer."
        defaultValue: true
    }

    SliderSetting {
        settingKey: "reachMm"
        label: "Swipe length"
        description: "How far the fingers travel before the bubble arms. A quick flick needs less."
        defaultValue: 30
        minimum: 15
        maximum: 60
        unit: "mm"
    }

    StringSetting {
        settingKey: "excluded"
        label: "Apps left alone"
        description: "App ids, or parts of one, between commas. For apps with their own swipe (a browser would go back twice) or that scroll sideways."
        placeholder: "librewolf, gimp"
        defaultValue: "librewolf"
    }

    ToggleSetting {
        settingKey: "pauseFullscreen"
        label: "Pause in fullscreen"
        description: "Nothing happens while the focused window is fullscreen: a game may use the side buttons."
        defaultValue: true
    }
}
