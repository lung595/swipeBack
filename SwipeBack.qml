import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "core/Swipe.js" as Swipe
import "ui" as Ui

// Two fingers across the touchpad go back or forward everywhere, Firefox's way: right is
// back, left forward, with Shelf's bubble at the screen's edge (ui/SwipeBubble.qml).
//
// The compositor has no such gesture and gives two-finger travel to the app as a scroll, so
// this reads the touchpad beside it: `libinput debug-events` (needs read access to the
// touchpad's event node, a udev uaccess rule the settings page spells out), whose finger
// scroll core/Swipe.js tells a swipe from. A swipe ends as one click of a virtual mouse's
// back or forward button (scripts/inject.py), which goes to what is under the pointer.
// The scroll itself still reaches the app: nothing here can take it away.
PluginComponent {
    id: root

    readonly property bool active: pluginData.active ?? true
    readonly property bool pauseFullscreen: pluginData.pauseFullscreen ?? true
    readonly property string excluded: pluginData.excluded ?? "librewolf"
    // The travel that arms the bubble, in libinput's units
    readonly property real reach: Math.max(15, Math.min(60, Number(pluginData.reachMm ?? 30) || 30)) * Swipe.perMm

    // The window with the keyboard, not the one under the pointer: Wayland tells no client
    // which that is. None while a panel of the shell has the keyboard.
    readonly property var win: ToplevelManager.activeToplevel
    readonly property bool paused: !active || pauseFullscreen && (win?.fullscreen ?? false) || Swipe.skips(win?.appId ?? "", excluded)

    // core/Swipe.js's state, and what the bubble shows of it
    property var swipe: Swipe.fresh()
    property real gone: 0
    property bool live: false
    property bool ahead: false

    // A touchpad could be read; the last swipe's end and how many acted (`dms ipc call swipeBack status`)
    property bool touchpad: false
    property string last: ""
    property int acted: 0

    function rest() {
        swipe = Swipe.fresh();
        live = false;
        gone = 0;
    }

    onPausedChanged: rest()

    function line(text) {
        if (text.indexOf("POINTER_SCROLL_FINGER") < 0) {
            // Only a touchpad has a tap setting
            if (text.indexOf("DEVICE_ADDED") >= 0 && /\stap[ (]/.test(text))
                touchpad = true;
            return;
        }
        const ev = Swipe.parse(text);
        if (!ev || paused)
            return;
        const end = Swipe.feed(swipe, ev, reach);
        // live first: the bubble keeps the way gone as the fingers left it
        live = swipe.lock === 1 && swipe.x !== 0;
        gone = swipe.x;
        if (gone !== 0)
            ahead = gone < 0;
        if (end === "")
            return;
        last = end;
        if (end !== "none" && injector.running) {
            injector.write(end + "\n");
            acted++;
        }
    }

    function sync() {
        reader.running = active;
        injector.running = active;
    }

    onActiveChanged: sync()

    // Starts both, and again if one died (a touchpad unplugged takes libinput with it)
    Timer {
        interval: 5000
        repeat: true
        triggeredOnStart: true
        running: root.active && !(reader.running && injector.running)
        onTriggered: root.sync()
    }

    // shortcut: with no --device, libinput opens every input device this user may read and
    // says so for the others on stderr; fine while that is the touchpad alone. Name the
    // devices if the user ever joins the input group.
    Process {
        id: reader

        command: ["libinput", "debug-events"]
        stdout: SplitParser {
            onRead: text => root.line(text)
        }
        onRunningChanged: {
            root.rest();
            if (!running)
                root.touchpad = false;
        }
    }

    Process {
        id: injector

        command: ["python3", Paths.strip(Qt.resolvedUrl("scripts/inject.py"))]
        stdinEnabled: true
    }

    // The bubble's own little window at the edge it comes from: there only while a swipe
    // shows, and nothing of it takes the pointer
    PanelWindow {
        id: edge

        screen: CompositorService.getFocusedScreen()
        visible: root.live || bubble.shown > 0.01
        color: "transparent"
        anchors.left: !root.ahead
        anchors.right: root.ahead
        implicitWidth: bubble.size * 1.5 + Theme.spacingS
        implicitHeight: bubble.size * 2
        mask: Region {}

        WlrLayershell.namespace: "dms:swipeback"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Ui.SwipeBubble {
            id: bubble

            t: Math.min(1, Math.abs(root.gone) / root.reach)
            ahead: root.ahead
            live: root.live
        }
    }

    IpcHandler {
        target: "swipeBack"

        function status(): string {
            return JSON.stringify({
                active: root.active,
                paused: root.paused,
                touchpad: root.touchpad,
                reading: reader.running,
                buttons: injector.running,
                focused: root.win?.appId ?? "",
                last: root.last,
                acted: root.acted
            });
        }
    }
}
