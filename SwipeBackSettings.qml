import QtQuick
import qs.Common
import qs.DCommon.Widgets
import qs.Modules.Plugins
import "components/settings"

// Swipe Back's settings: Sands' page (components/settings/SettingsPage.qml: search, section
// rail, one section at a time) under the one notice the plugin cannot act on itself. The keys
// and defaults, the ones SwipeBack.qml reads, are listed in components/settings/Sections.js.
PluginSettings {
    id: root

    pluginId: "swipeBack"

    readonly property var daemon: pluginService?.pluginDaemonInstances?.[pluginId] ?? null

    // The one thing the plugin cannot do itself: the touchpad is root's to read
    StyledText {
        width: parent.width
        visible: root.daemon !== null && root.daemon.active && root.daemon.touchpadOn && !root.daemon.touchpad
        wrapMode: Text.Wrap
        color: Theme.error
        font.pixelSize: Theme.fontSizeSmall
        text: "No touchpad can be read. Allow it once, as root, then restart the shell:\n\n"
            + "echo 'ACTION!=\"remove\", SUBSYSTEM==\"input\", KERNEL==\"event*\", ENV{ID_INPUT_TOUCHPAD}==\"1\", TAG+=\"uaccess\"' | sudo tee /etc/udev/rules.d/70-touchpad-uaccess.rules\n"
            + "sudo udevadm control --reload && sudo udevadm trigger -s input -c change"
    }

    SettingsPage {}
}
