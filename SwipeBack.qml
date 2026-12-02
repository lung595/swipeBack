import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import qs.Common
import qs.Services
import qs.Modules.Plugins
import "core/Swipe.js" as Swipe
import "ui/Styles.js" as Styles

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

    // The settings, keys and defaults as SwipeBackSettings.qml shows them
    readonly property bool active: pluginData.active ?? true
    readonly property bool pauseFullscreen: pluginData.pauseFullscreen ?? true
    // Browsers with a swipe of their own: one more would go back twice
    readonly property string excluded: pluginData.excluded ?? "firefox, librewolf, zen, floorp, waterfox"
    readonly property string appMode: pluginData.appMode ?? "all"
    readonly property string onlyApps: pluginData.onlyApps ?? ""
    readonly property bool invert: pluginData.invert ?? false
    readonly property bool forwardOn: pluginData.forward ?? true
    readonly property var tune: ({
            flick: pluginData.flick ?? "normal",
            angle: pluginData.angle ?? "normal"
        })
    readonly property bool keys: pluginData.action === "keys"
    readonly property bool indicator: pluginData.indicator ?? true
    readonly property string style: pluginData.bubbleStyle ?? "expressive"
    readonly property real sizeScale: ({
            small: 0.8,
            large: 1.3
        })[pluginData.bubbleSize] ?? 1
    readonly property bool neutral: pluginData.bubbleColor === "neutral"
    readonly property bool reduceMotion: pluginData.reduceMotion ?? false
    // The travel that arms the bubble, in libinput's units
    readonly property real reach: Math.max(15, Math.min(60, Number(pluginData.reachMm ?? 30) || 30)) * Swipe.perMm

    // The window with the keyboard, not the one under the pointer: Wayland tells no client
    // which that is. None while a panel of the shell has the keyboard.
    readonly property var win: ToplevelManager.activeToplevel
    readonly property bool paused: !active || pauseFullscreen && (win?.fullscreen ?? false) || !Swipe.allows(win?.appId ?? "", appMode, excluded, onlyApps)

    // core/Swipe.js's state, and what the bubble shows of it
    property var swipe: Swipe.fresh()
    property real gone: 0
    property bool live: false
    property bool fromRight: false
    property bool forward: false
    property string outcome: ""
    // A release now would act, quick flicks included: the styles' armed look
    property bool armed: false
    // The fingers' height on the touchpad as the swipe began (mm), and how far up (-) or down
    // (+) they wandered since, eased into -1..1: the bubble follows a little
    property real startY: NaN
    property real drift: 0

    onLiveChanged: if (live)
        drift = 0

    // A touchpad could be read; the last swipe's end, how many acted, and the last ten swipes as
    // { mm, speed (mm/s), end } (`dms ipc call swipeBack status`, the settings' report)
    property bool touchpad: false
    // Its event node, for scripts/fingers.py
    property string pad: ""
    property string last: ""
    property int acted: 0
    property var recent: []

    function rest() {
        swipe = Swipe.fresh();
        live = false;
        gone = 0;
    }

    onPausedChanged: rest()

    function line(text) {
        if (text.indexOf("POINTER_SCROLL_FINGER") < 0) {
            // Only a touchpad has a tap setting
            if (text.indexOf("DEVICE_ADDED") >= 0 && /\stap[ (]/.test(text)) {
                touchpad = true;
                if (pad === "")
                    pad = /event\d+/.exec(text)?.[0] ?? "";
            }
            return;
        }
        const ev = Swipe.parse(text);
        if (!ev || paused)
            return;
        const far = swipe.x, speed = ev.stop ? Swipe.speed(swipe, ev.t) : 0;
        const end = Swipe.act(Swipe.feed(swipe, ev, reach, tune), invert, forwardOn);
        // What the fingers' way would do: no bubble for a forward that is turned off
        const goes = Swipe.act(swipe.x > 0 ? "back" : "forward", invert, true);
        // live first: the bubble keeps the way gone as the fingers left it
        live = swipe.lock === 1 && swipe.x !== 0 && (forwardOn || goes === "back");
        armed = live && Swipe.ready(swipe, ev.t, reach, tune);
        gone = swipe.x;
        if (gone !== 0) {
            fromRight = gone < 0;
            forward = goes === "forward";
        }
        if (live)
            outcome = "";
        if (end === "")
            return;
        outcome = end;
        last = end;
        recent = recent.concat([{
                mm: Math.round(Math.abs(far) / Swipe.perMm),
                speed: Math.round(speed / Swipe.perMm),
                end: end
            }]).slice(-10);
        if (end !== "none" && injector.running) {
            injector.write((keys ? "key " : "") + end + "\n");
            acted++;
        }
    }

    // A line of scripts/fingers.py: "y <mm>" or "up"
    function finger(text) {
        if (text === "up" || !live) {
            startY = text === "up" ? NaN : Number(text.slice(2));
            return;
        }
        const y = Number(text.slice(2));
        if (isNaN(startY))
            startY = y;
        // 12 mm of wander is most of the way; tanh keeps it from ever running off
        drift = Math.tanh((y - startY) / 12);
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
            if (!running) {
                root.touchpad = false;
                root.pad = "";
            }
        }
    }

    // libinput keeps the sideways swipe level (dy 0), so the fingers' height comes from here
    Process {
        id: fingers

        command: ["python3", Paths.strip(Qt.resolvedUrl("scripts/fingers.py")), "/dev/input/" + root.pad]
        running: reader.running && root.pad !== ""
        stdout: SplitParser {
            onRead: text => root.finger(text)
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
        visible: root.indicator && (root.live || (bubble.item?.shown ?? 0) > 0.01)
        color: "transparent"
        anchors.left: !root.fromRight
        anchors.right: root.fromRight
        // A style that asks for no height has the whole edge
        anchors.top: !(bubble.item?.stageHeight > 0)
        anchors.bottom: !(bubble.item?.stageHeight > 0)
        implicitWidth: bubble.item?.stageWidth ?? 1
        implicitHeight: bubble.item?.stageHeight ?? 1
        mask: Region {}

        WlrLayershell.namespace: "dms:swipeback"
        WlrLayershell.layer: WlrLayer.Overlay
        WlrLayershell.exclusiveZone: -1
        WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

        Loader {
            id: bubble

            anchors.fill: parent
            source: Qt.resolvedUrl("ui/" + Styles.style(root.style).file)
            // Every style takes these (ui/expressive/SwipeBubble.qml lists them); live last, so
            // the others are in when a style sees the fingers leave
            onLoaded: {
                const inputs = {
                    t: () => Math.abs(root.gone) / root.reach,
                    armed: () => root.armed,
                    fromRight: () => root.fromRight,
                    forward: () => root.forward,
                    outcome: () => root.outcome,
                    sizeScale: () => root.sizeScale,
                    neutral: () => root.neutral,
                    reduceMotion: () => root.reduceMotion,
                    drift: () => root.drift,
                    live: () => root.live
                };
                for (const key in inputs)
                    item[key] = Qt.binding(inputs[key]);
            }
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
                style: root.style,
                drawn: bubble.status === Loader.Ready,
                last: root.last,
                acted: root.acted,
                recent: root.recent
            });
        }
    }
}
